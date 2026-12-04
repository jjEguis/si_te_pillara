package main

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
	"log/slog"
	"net"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/stdlib"
	"github.com/jjEguis/si_te_pillara/backend/internal/api"
	"github.com/jjEguis/si_te_pillara/backend/internal/games"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/database"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/httpapi"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/metrics"
)

func main() {
	slog.SetDefault(slog.New(slog.NewJSONHandler(os.Stderr, nil)))
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()
	if err := run(ctx); err != nil {
		slog.Error("api stopped", "error", err)
		os.Exit(1)
	}
}

func run(ctx context.Context) error {
	cfg, err := pgx.ParseConfig(os.Getenv("DATABASE_URL"))
	if err != nil {
		return errors.New("invalid database configuration")
	}
	db := stdlib.OpenDB(*cfg)
	defer db.Close()
	database.ConfigurePool(db)

	startup, cancel := context.WithTimeout(ctx, 45*time.Second)
	err = database.Migrate(startup, db)
	cancel()
	if err != nil {
		slog.Error("database migration failed", "errorType", fmt.Sprintf("%T", err))
		return errors.New("database migration or connection failed")
	}

	address := os.Getenv("HTTP_ADDR")
	if address == "" {
		address = "127.0.0.1:8080"
	}
	proxyIP, err := httpapi.ProxyIP(os.Getenv("TRUSTED_PROXY_CIDRS"))
	if err != nil {
		return err
	}
	maintenance, stopMaintenance := context.WithCancel(ctx)
	defer stopMaintenance()
	go purgeExpiredResults(maintenance, db)
	recorder := &metrics.Recorder{}
	if metricsAddr := os.Getenv("METRICS_ADDR"); metricsAddr != "" {
		listener, err := net.Listen("tcp", metricsAddr)
		if err != nil {
			return err
		}
		mux := http.NewServeMux()
		mux.Handle("GET /metrics", recorder)
		admin := &http.Server{Handler: mux, ReadHeaderTimeout: 3 * time.Second, WriteTimeout: 5 * time.Second}
		defer admin.Close()
		go func() {
			if err := admin.Serve(listener); !errors.Is(err, http.ErrServerClosed) {
				slog.Error("metrics stopped", "error", err)
			}
		}()
	}
	server := &http.Server{
		Addr: address, Handler: proxyIP(api.NewObserved(db, recorder)),
		ReadHeaderTimeout: 3 * time.Second, ReadTimeout: 10 * time.Second,
		WriteTimeout: 10 * time.Second, IdleTimeout: 60 * time.Second, MaxHeaderBytes: 16 << 10,
	}
	done := make(chan error, 1)
	go func() {
		slog.Info("api listening", "address", address)
		done <- server.ListenAndServe()
	}()
	select {
	case err := <-done:
		if !errors.Is(err, http.ErrServerClosed) {
			return err
		}
		return nil
	case <-ctx.Done():
		shutdown, cancel := context.WithTimeout(context.Background(), 10*time.Second)
		defer cancel()
		return server.Shutdown(shutdown)
	}
}

func purgeExpiredResults(ctx context.Context, db *sql.DB) {
	ticker := time.NewTicker(time.Hour)
	defer ticker.Stop()
	for {
		batch, cancel := context.WithTimeout(ctx, 10*time.Second)
		err := games.PurgeExpiredResults(batch, db)
		cancel()
		if err != nil && ctx.Err() == nil {
			slog.Warn("expired game results cleanup failed", "errorType", fmt.Sprintf("%T", err))
		}
		select {
		case <-ctx.Done():
			return
		case <-ticker.C:
		}
	}
}
