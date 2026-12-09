package users

import (
	"context"
	"errors"
	"net/http"
	"net/mail"
	"strings"
	"time"
	"unicode"
	"unicode/utf8"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5/pgconn"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/database/dbgen"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/httpapi"
)

type Profile struct {
	ID                uuid.UUID `json:"id"`
	Email             string    `json:"email"`
	DisplayName       string    `json:"displayName"`
	CreatedAt         time.Time `json:"createdAt"`
	HasAvatar         bool      `json:"hasAvatar,omitempty"`
	HasUploadedAvatar bool      `json:"hasUploadedAvatar,omitempty"`
}

var ErrEmailExists = errors.New("email already in use")

func Email(value string) (string, bool) {
	value = strings.ToLower(strings.TrimSpace(value))
	if len(value) > 254 || strings.ContainsAny(value, " <>\t\r\n") {
		return "", false
	}
	addr, err := mail.ParseAddress(value)
	return value, err == nil && addr.Address == value
}

func Name(value string) (string, bool) {
	value = strings.TrimSpace(value)
	return value, utf8.RuneCountInString(value) >= 1 &&
		utf8.RuneCountInString(value) <= 60 && strings.IndexFunc(value, unicode.IsControl) < 0
}

func profile(u dbgen.User) Profile {
	return Profile{ID: u.ID, Email: u.Email, DisplayName: u.DisplayName, CreatedAt: u.CreatedAt.UTC()}
}

func Create(ctx context.Context, q *dbgen.Queries, email, name string) (Profile, error) {
	u, err := q.CreateUser(ctx, dbgen.CreateUserParams{Email: email, DisplayName: name})
	var conflict *pgconn.PgError
	if errors.As(err, &conflict) && conflict.Code == "23505" && conflict.ConstraintName == "users_email_key" {
		return Profile{}, ErrEmailExists
	}
	return profile(u), err
}

func ByEmail(ctx context.Context, q *dbgen.Queries, email string) (Profile, error) {
	u, err := q.GetUserByEmail(ctx, email)
	return profile(u), err
}

func Lock(ctx context.Context, q *dbgen.Queries, id uuid.UUID) error {
	_, err := q.LockUser(ctx, id)
	return err
}

type Handler struct{ Queries *dbgen.Queries }

func (h Handler) Get(w http.ResponseWriter, r *http.Request) {
	u, err := h.Queries.GetUser(r.Context(), httpapi.User(r).UserID)
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	h.writeProfile(w, r, u)
}

func (h Handler) Patch(w http.ResponseWriter, r *http.Request) {
	var input struct {
		DisplayName string `json:"displayName"`
	}
	if !httpapi.ReadJSON(w, r, &input) {
		return
	}
	name, ok := Name(input.DisplayName)
	if !ok {
		httpapi.Error(w, r, http.StatusBadRequest, "INVALID_DISPLAY_NAME", "Escribe un nombre de 1 a 60 caracteres.")
		return
	}
	u, err := h.Queries.RenameUser(r.Context(), dbgen.RenameUserParams{ID: httpapi.User(r).UserID, DisplayName: name})
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	h.writeProfile(w, r, u)
}

func (h Handler) writeProfile(w http.ResponseWriter, r *http.Request, u dbgen.User) {
	flags, err := h.Queries.GetAvatarFlags(r.Context(), u.ID)
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	p := profile(u)
	p.HasAvatar = flags.HasAvatar
	p.HasUploadedAvatar = flags.HasUploadedAvatar
	httpapi.JSON(w, http.StatusOK, p)
}
