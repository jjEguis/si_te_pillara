package metrics

import (
	"encoding/json"
	"net/http"
	"sync"
	"sync/atomic"
	"time"

	"github.com/go-chi/chi/v5"
	"github.com/go-chi/chi/v5/middleware"
)

var bounds = [...]int{10, 25, 50, 100, 200, 300, 500, 1000}

type route struct {
	Requests     uint64              `json:"requests"`
	ClientErrors uint64              `json:"clientErrors"`
	ServerErrors uint64              `json:"serverErrors"`
	Latency      [len(bounds)]uint64 `json:"latencyAtMost"`
}

type Recorder struct {
	mu        sync.Mutex
	routes    map[string]route
	Open      atomic.Int64
	Sent      atomic.Uint64
	Overloads atomic.Uint64
}

func (m *Recorder) REST(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		// WebSocket connections have their own counters and outlive requests.
		if r.URL.Path == "/v1/realtime" {
			next.ServeHTTP(w, r)
			return
		}
		start := time.Now()
		writer := middleware.NewWrapResponseWriter(w, r.ProtoMajor)
		next.ServeHTTP(writer, r)
		status := writer.Status()
		name := chi.RouteContext(r.Context()).RoutePattern()
		if name == "" || status == http.StatusNotFound || status == http.StatusMethodNotAllowed {
			name = "unmatched"
		}
		method := r.Method
		switch method {
		case "GET", "POST", "PATCH", "DELETE", "OPTIONS":
		default:
			method = "other"
		}
		key := method + " " + name
		elapsed := time.Since(start)
		m.mu.Lock()
		defer m.mu.Unlock()
		if m.routes == nil {
			m.routes = make(map[string]route)
		}
		values := m.routes[key]
		values.Requests++
		if status >= 500 {
			values.ServerErrors++
		} else if status >= 400 {
			values.ClientErrors++
		}
		for i, bound := range bounds {
			if elapsed <= time.Duration(bound)*time.Millisecond {
				values.Latency[i]++
			}
		}
		m.routes[key] = values
	})
}

func (m *Recorder) ServeHTTP(w http.ResponseWriter, _ *http.Request) {
	m.mu.Lock()
	routes := make(map[string]route, len(m.routes))
	for name, value := range m.routes {
		routes[name] = value
	}
	m.mu.Unlock()
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.Header().Set("Cache-Control", "no-store")
	_ = json.NewEncoder(w).Encode(map[string]any{
		"latencyBoundsMs": bounds,
		"rest":            routes,
		"websocket": map[string]any{
			"open": m.Open.Load(), "sent": m.Sent.Load(), "overloads": m.Overloads.Load(),
		},
	})
}
