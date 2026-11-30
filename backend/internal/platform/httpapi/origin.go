package httpapi

import (
	"net/http"
	"strings"
)

func Origins(config string) func(string) bool {
	if config == "" {
		config = "http://localhost:8085,http://127.0.0.1:8085"
	}
	allowed := make(map[string]bool)
	for _, origin := range strings.Split(config, ",") {
		allowed[strings.TrimSpace(origin)] = true
	}
	return func(origin string) bool { return origin != "" && allowed[origin] }
}

func CORS(allowed func(string) bool) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			w.Header().Add("Vary", "Origin")
			if origin := r.Header.Get("Origin"); allowed(origin) {
				w.Header().Set("Access-Control-Allow-Origin", origin)
				if r.Method == http.MethodOptions && r.Header.Get("Access-Control-Request-Method") != "" {
					w.Header().Set("Access-Control-Allow-Methods", "GET, POST, PATCH, DELETE, OPTIONS")
					w.Header().Set("Access-Control-Allow-Headers", "Authorization, Content-Type, Idempotency-Key")
					w.WriteHeader(http.StatusNoContent)
					return
				}
			}
			next.ServeHTTP(w, r)
		})
	}
}
