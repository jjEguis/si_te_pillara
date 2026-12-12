package api

import (
	"context"
	"database/sql"
	"net/http"
	"os"
	"time"

	"github.com/go-chi/chi/v5"
	"github.com/google/uuid"
	"github.com/jjEguis/si_te_pillara/backend/internal/auth"
	"github.com/jjEguis/si_te_pillara/backend/internal/billing"
	"github.com/jjEguis/si_te_pillara/backend/internal/catalog"
	"github.com/jjEguis/si_te_pillara/backend/internal/couples"
	"github.com/jjEguis/si_te_pillara/backend/internal/games"
	"github.com/jjEguis/si_te_pillara/backend/internal/media"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/database/dbgen"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/httpapi"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/metrics"
	"github.com/jjEguis/si_te_pillara/backend/internal/realtime"
	"github.com/jjEguis/si_te_pillara/backend/internal/users"
)

func New(db *sql.DB) http.Handler {
	return NewObserved(db, &metrics.Recorder{})
}

func NewObserved(db *sql.DB, recorder *metrics.Recorder) http.Handler {
	q := dbgen.New(db)
	accounts := auth.New(db, q)
	profiles := users.Handler{Queries: q}
	origin := httpapi.Origins(os.Getenv("WEB_ORIGIN"))
	hub := realtime.New(db, accounts.Authenticate, accounts.Valid, origin)
	hub.Metrics = recorder
	accounts.OnRevoke = hub.Revoke
	remote := games.Service{DB: db, Publish: hub.Publish}
	pairs := couples.Handler{DB: db, Queries: q, EndGames: games.EndCouple, InviteCodeKey: []byte(os.Getenv("INVITE_CODE_KEY")),
		OnChange: func(users []uuid.UUID) { hub.Publish(games.Event{Type: "couple.changed"}, users) }}
	categories := catalog.Handler{Queries: q}
	mediaFiles := media.Handler{}
	premium := billing.Handler{
		Store:     q,
		Verifier:  billing.GoogleFromEnv(),
		ProductID: os.Getenv("GOOGLE_PLAY_PREMIUM_PRODUCT_ID"),
	}

	router := chi.NewRouter()
	router.Use(httpapi.RequestID)
	router.Use(recorder.REST)
	router.Use(httpapi.CORS(origin))
	router.Use(func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			ctx, cancel := context.WithTimeout(r.Context(), 5*time.Second)
			defer cancel()
			next.ServeHTTP(w, r.WithContext(ctx))
		})
	})
	router.NotFound(func(w http.ResponseWriter, r *http.Request) {
		httpapi.Error(w, r, http.StatusNotFound, "NOT_FOUND", "No encontramos ese recurso.")
	})
	router.MethodNotAllowed(func(w http.ResponseWriter, r *http.Request) {
		httpapi.Error(w, r, http.StatusMethodNotAllowed, "METHOD_NOT_ALLOWED", "Ese método no está disponible para el recurso.")
	})
	router.Get("/healthz", func(w http.ResponseWriter, _ *http.Request) {
		httpapi.JSON(w, http.StatusOK, map[string]string{"status": "ok"})
	})
	router.Get("/readyz", func(w http.ResponseWriter, r *http.Request) {
		ctx, cancel := context.WithTimeout(r.Context(), time.Second)
		defer cancel()
		if err := db.PingContext(ctx); err != nil {
			httpapi.Error(w, r, http.StatusServiceUnavailable, "NOT_READY", "La base de datos no está disponible.")
			return
		}
		httpapi.JSON(w, http.StatusOK, map[string]string{"status": "ok"})
	})
	router.Get("/media/*", mediaFiles.Get)
	router.Route("/v1", func(v1 chi.Router) {
		v1.Get("/categories", categories.List)
		v1.Get("/catalog/{slug}", categories.Get)
		v1.With(httpapi.LimitIP(90, time.Minute)).Get("/realtime", hub.Connect)
		v1.With(httpapi.LimitIP(10, time.Minute)).Post("/auth/register", accounts.Register)
		v1.With(httpapi.LimitIP(20, time.Minute)).Post("/auth/login", accounts.Login)
		v1.With(httpapi.LimitIP(20, time.Minute)).Post("/auth/google", accounts.GoogleLogin(auth.GoogleTokens(os.Getenv("GOOGLE_CLIENT_ID")), nil))
		v1.With(httpapi.LimitIP(30, time.Minute)).Post("/auth/refresh", accounts.Refresh)
		v1.Group(func(private chi.Router) {
			private.Use(accounts.Require)
			remote.Bind(private)
			private.With(httpapi.LimitIP(60, time.Minute)).Post("/realtime/tickets", hub.Ticket)
			private.Post("/auth/logout", accounts.Logout)
			private.Get("/me", profiles.Get)
			private.Patch("/me", profiles.Patch)
			private.Get("/entitlements/me", premium.Get)
			private.Get("/me/catalog/{slug}", categories.Mine)
			private.With(httpapi.LimitIP(10, time.Minute)).Post("/billing/google/verify", premium.VerifyGoogle)
			private.Post("/me/avatar", profiles.UploadAvatar)
			private.Delete("/me/avatar", profiles.DeleteAvatar)
			private.Get("/users/{id}/avatar", profiles.Avatar)
			private.With(httpapi.LimitIP(15, time.Minute)).Post("/couples/invitations", pairs.Invite)
			private.With(httpapi.LimitIP(20, time.Minute)).Post("/couples/join", pairs.Join)
			private.Get("/couples/me", pairs.Get)
			private.Delete("/couples/me", pairs.Delete)
		})
	})
	return router
}
