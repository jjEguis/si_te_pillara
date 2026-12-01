package auth

import (
	"context"
	"database/sql"
	"errors"
	"net/http"
	"strings"
	"time"

	"github.com/google/uuid"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/database/dbgen"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/httpapi"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/tokens"
	"github.com/jjEguis/si_te_pillara/backend/internal/users"
)

const tokenBytes = 32

type Handler struct {
	OnRevoke func(uuid.UUID)
	db       *sql.DB
	queries  *dbgen.Queries
	work     chan struct{}
	dummy    []byte
}

func New(db *sql.DB, q *dbgen.Queries) *Handler {
	return &Handler{db: db, queries: q, work: make(chan struct{}, 4), dummy: hashPassword("dummy login record")}
}

type session struct {
	AccessToken      string    `json:"accessToken"`
	RefreshToken     string    `json:"refreshToken"`
	AccessExpiresAt  time.Time `json:"accessExpiresAt"`
	RefreshExpiresAt time.Time `json:"refreshExpiresAt"`
}

func newSession(ctx context.Context, q *dbgen.Queries, userID uuid.UUID) (session, error) {
	access, accessHash := tokens.New(tokenBytes)
	refresh, refreshHash := tokens.New(tokenBytes)
	row, err := q.CreateSession(ctx, dbgen.CreateSessionParams{
		UserID: userID, AccessHash: accessHash, RefreshHash: refreshHash,
	})
	return session{
		AccessToken: access, RefreshToken: refresh,
		AccessExpiresAt: row.AccessExpiresAt.UTC(), RefreshExpiresAt: row.ExpiresAt.UTC(),
	}, err
}

func (h *Handler) reserve(w http.ResponseWriter, r *http.Request) bool {
	select {
	case h.work <- struct{}{}:
		return true
	default:
		w.Header().Set("Retry-After", "1")
		httpapi.Error(w, r, http.StatusTooManyRequests, "RATE_LIMITED", "Inténtalo de nuevo en unos momentos.")
		return false
	}
}

func (h *Handler) Register(w http.ResponseWriter, r *http.Request) {
	var input struct {
		Email       string `json:"email"`
		Password    string `json:"password"`
		DisplayName string `json:"displayName"`
	}
	if !httpapi.ReadJSON(w, r, &input) {
		return
	}
	email, emailOK := users.Email(input.Email)
	name, nameOK := users.Name(input.DisplayName)
	if !emailOK || !nameOK || !validPassword(input.Password) {
		httpapi.Error(w, r, http.StatusBadRequest, "INVALID_REGISTRATION", "Revisa el correo, el nombre y la contraseña de al menos 12 caracteres y hasta 128 bytes.")
		return
	}
	if !h.reserve(w, r) {
		return
	}
	hash := hashPassword(input.Password)
	<-h.work

	ctx := r.Context()
	tx, err := h.db.BeginTx(ctx, nil)
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	defer tx.Rollback()
	q := h.queries.WithTx(tx)

	profile, err := users.Create(ctx, q, email, name)
	if errors.Is(err, users.ErrEmailExists) {
		httpapi.Error(w, r, http.StatusConflict, "EMAIL_EXISTS", "Ya existe una cuenta con ese correo.")
		return
	}
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	if err := q.CreateCredentials(ctx, dbgen.CreateCredentialsParams{UserID: profile.ID, PasswordHash: hash}); err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	tokens, err := newSession(ctx, q, profile.ID)
	if err == nil {
		err = tx.Commit()
	}
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	httpapi.JSON(w, http.StatusCreated, tokens)
}

func (h *Handler) Login(w http.ResponseWriter, r *http.Request) {
	var input struct {
		Email    string `json:"email"`
		Password string `json:"password"`
	}
	if !httpapi.ReadJSON(w, r, &input) {
		return
	}
	email, ok := users.Email(input.Email)
	if !ok || !validPassword(input.Password) {
		httpapi.Unauthorized(w, r)
		return
	}
	ctx := r.Context()
	profile, err := users.ByEmail(ctx, h.queries, email)
	record := h.dummy
	hasPassword := false
	switch {
	case err == nil:
		hash, err := h.queries.GetPasswordHash(ctx, profile.ID)
		if err == nil {
			record = hash
			hasPassword = true
		} else if !errors.Is(err, sql.ErrNoRows) {
			httpapi.Internal(w, r, err)
			return
		}
	case !errors.Is(err, sql.ErrNoRows):
		httpapi.Internal(w, r, err)
		return
	}
	if !h.reserve(w, r) {
		return
	}
	matches := verifyPassword(input.Password, record)
	<-h.work
	if !matches || !hasPassword {
		httpapi.Unauthorized(w, r)
		return
	}
	tokens, err := newSession(ctx, h.queries, profile.ID)
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	httpapi.JSON(w, http.StatusOK, tokens)
}

func (h *Handler) Refresh(w http.ResponseWriter, r *http.Request) {
	var input struct {
		RefreshToken string `json:"refreshToken"`
	}
	if !httpapi.ReadJSON(w, r, &input) {
		return
	}
	hash := tokens.Hash(input.RefreshToken, tokenBytes)
	if hash == nil {
		httpapi.Unauthorized(w, r)
		return
	}
	access, accessHash := tokens.New(tokenBytes)
	refresh, refreshHash := tokens.New(tokenBytes)
	row, err := h.queries.RotateSession(r.Context(), dbgen.RotateSessionParams{
		CurrentRefreshHash: hash, NextAccessHash: accessHash, NextRefreshHash: refreshHash,
	})
	if errors.Is(err, sql.ErrNoRows) {
		httpapi.Unauthorized(w, r)
		return
	}
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	if h.OnRevoke != nil {
		h.OnRevoke(row.ID)
	}
	httpapi.JSON(w, http.StatusOK, session{
		AccessToken: access, RefreshToken: refresh,
		AccessExpiresAt: row.AccessExpiresAt.UTC(), RefreshExpiresAt: row.ExpiresAt.UTC(),
	})
}

func (h *Handler) Authenticate(ctx context.Context, header string) (httpapi.Identity, error) {
	scheme, code, valid := strings.Cut(header, " ")
	hash := tokens.Hash(code, tokenBytes)
	if !valid || !strings.EqualFold(scheme, "Bearer") || hash == nil {
		return httpapi.Identity{}, sql.ErrNoRows
	}
	row, err := h.queries.FindSession(ctx, hash)
	return httpapi.Identity{UserID: row.UserID, SessionID: row.ID, AccessHash: hash}, err
}

func (h *Handler) Valid(ctx context.Context, user httpapi.Identity) bool {
	row, err := h.queries.FindSession(ctx, user.AccessHash)
	return err == nil && row.UserID == user.UserID && row.ID == user.SessionID
}

func (h *Handler) Require(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		user, err := h.Authenticate(r.Context(), r.Header.Get("Authorization"))
		if errors.Is(err, sql.ErrNoRows) {
			httpapi.Unauthorized(w, r)
			return
		}
		if err != nil {
			httpapi.Internal(w, r, err)
			return
		}
		next.ServeHTTP(w, httpapi.WithIdentity(r, user))
	})
}

func (h *Handler) Logout(w http.ResponseWriter, r *http.Request) {
	if err := h.queries.RevokeSession(r.Context(), httpapi.User(r).SessionID); err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	if h.OnRevoke != nil {
		h.OnRevoke(httpapi.User(r).SessionID)
	}
	w.WriteHeader(http.StatusNoContent)
}
