package api

import (
	"context"
	"database/sql"
	"net/http"
	"time"

	"github.com/go-chi/chi/v5"
	"github.com/jjEguis/si_te_pillara/backend/internal/auth"
	"github.com/jjEguis/si_te_pillara/backend/internal/catalog"
	"github.com/jjEguis/si_te_pillara/backend/internal/couples"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/database/dbgen"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/httpapi"
	"github.com/jjEguis/si_te_pillara/backend/internal/users"
)

func New(db *sql.DB) http.Handler {
	q := dbgen.New(db)
	accounts := auth.New(db, q)
	profiles := users.Handler{Queries: q}
	pairs := couples.Handler{DB: db, Queries: q}
	categories := catalog.Handler{Queries: q}

	router := chi.NewRouter()
	router.Use(httpapi.RequestID)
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
	router.Route("/v1", func(v1 chi.Router) {
		v1.Get("/categories", categories.List)
		v1.With(httpapi.LimitIP(10, time.Minute)).Post("/auth/register", accounts.Register)
		v1.With(httpapi.LimitIP(20, time.Minute)).Post("/auth/login", accounts.Login)
		v1.With(httpapi.LimitIP(30, time.Minute)).Post("/auth/refresh", accounts.Refresh)
		v1.Group(func(private chi.Router) {
			private.Use(accounts.Require)
			private.Post("/auth/logout", accounts.Logout)
			private.Get("/me", profiles.Get)
			private.Patch("/me", profiles.Patch)
			private.With(httpapi.LimitIP(15, time.Minute)).Post("/couples/invitations", pairs.Invite)
			private.With(httpapi.LimitIP(20, time.Minute)).Post("/couples/join", pairs.Join)
			private.Get("/couples/me", pairs.Get)
			private.Delete("/couples/me", pairs.Delete)
		})
	})
	return router
}
