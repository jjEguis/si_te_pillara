package auth

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"log/slog"
	"net/http"
	"strings"
	"time"

	"github.com/coreos/go-oidc/v3/oidc"
	"github.com/google/uuid"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/database/dbgen"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/httpapi"
	"github.com/jjEguis/si_te_pillara/backend/internal/users"
)

type GoogleVerifier interface {
	Verify(context.Context, string) (*oidc.IDToken, error)
}

func GoogleTokens(clientID string) GoogleVerifier {
	if clientID = strings.TrimSpace(clientID); clientID == "" {
		return nil
	}
	ctx := oidc.ClientContext(context.Background(), &http.Client{Timeout: 4 * time.Second})
	keys := oidc.NewRemoteKeySet(ctx, "https://www.googleapis.com/oauth2/v3/certs")
	return oidc.NewVerifier("https://accounts.google.com", keys, &oidc.Config{ClientID: clientID})
}

func (h *Handler) GoogleLogin(verifier GoogleVerifier, avatarTransport http.RoundTripper) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Cache-Control", "no-store")
		if verifier == nil {
			httpapi.Error(w, r, http.StatusServiceUnavailable, "GOOGLE_DISABLED", "El acceso con Google no está disponible.")
			return
		}
		var input struct {
			IDToken string `json:"idToken"`
		}
		if !httpapi.ReadJSON(w, r, &input) {
			return
		}
		if input.IDToken == "" {
			httpapi.Unauthorized(w, r)
			return
		}
		ctx := r.Context()
		token, err := verifier.Verify(ctx, input.IDToken)
		var claims struct {
			Email    string          `json:"email"`
			Verified bool            `json:"email_verified"`
			Name     string          `json:"name"`
			Picture  json.RawMessage `json:"picture"`
		}
		if err != nil || token.Claims(&claims) != nil || !claims.Verified || token.Subject == "" || len(token.Subject) > 255 {
			httpapi.Error(w, r, http.StatusUnauthorized, "INVALID_GOOGLE_CREDENTIAL", "No pudimos verificar tu cuenta de Google. Inténtalo de nuevo.")
			return
		}
		email, ok := users.Email(claims.Email)
		if !ok {
			httpapi.Unauthorized(w, r)
			return
		}
		name, ok := users.Name(claims.Name)
		if !ok {
			name = "Usuario"
		}

		tx, err := h.db.BeginTx(ctx, nil)
		if err != nil {
			httpapi.Internal(w, r, err)
			return
		}
		defer tx.Rollback()
		q := h.queries.WithTx(tx)
		userID, err := googleAccount(ctx, q, token.Subject, email, name)
		if errors.Is(err, users.ErrEmailExists) {
			httpapi.Error(w, r, http.StatusConflict, "EMAIL_EXISTS", "Ya existe una cuenta con ese correo. Usa el método con el que la creaste.")
			return
		}
		if err != nil {
			httpapi.Internal(w, r, err)
			return
		}
		session, err := newSession(ctx, q, userID)
		if err == nil {
			err = tx.Commit()
		}
		if err != nil {
			httpapi.Internal(w, r, err)
			return
		}
		var picture string
		if len(claims.Picture) > 0 {
			_ = json.Unmarshal(claims.Picture, &picture)
		}
		if err := users.SaveGoogleAvatar(ctx, h.queries, avatarTransport, userID, picture); err != nil {
			slog.WarnContext(ctx, "could not update Google avatar")
		}
		httpapi.JSON(w, http.StatusOK, session)
	}
}

func googleAccount(ctx context.Context, q *dbgen.Queries, subject, email, name string) (uuid.UUID, error) {
	// Serialize first sign-in for a subject across API instances.
	if err := q.LockGoogleSubject(ctx, subject); err != nil {
		return uuid.Nil, err
	}
	id, err := q.FindGoogleAccount(ctx, subject)
	if !errors.Is(err, sql.ErrNoRows) {
		return id, err
	}
	user, err := users.Create(ctx, q, email, name)
	if err != nil {
		return uuid.Nil, err
	}
	return user.ID, q.CreateGoogleAccount(ctx, dbgen.CreateGoogleAccountParams{Subject: subject, UserID: user.ID})
}
