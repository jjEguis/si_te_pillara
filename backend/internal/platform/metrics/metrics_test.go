package metrics

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/go-chi/chi/v5"
)

func TestRESTUsesRoutePatterns(t *testing.T) {
	recorder := &Recorder{}
	router := chi.NewRouter()
	router.Use(recorder.REST)
	router.Get("/profile/{id}", func(w http.ResponseWriter, _ *http.Request) {
		w.WriteHeader(http.StatusServiceUnavailable)
	})
	router.ServeHTTP(httptest.NewRecorder(), httptest.NewRequest("GET", "/profile/private-id?token=secret-token", nil))
	router.ServeHTTP(httptest.NewRecorder(), httptest.NewRequest("GET", "/private-other", nil))

	response := httptest.NewRecorder()
	recorder.ServeHTTP(response, httptest.NewRequest("GET", "/metrics", nil))
	if strings.Contains(response.Body.String(), "private-") || strings.Contains(response.Body.String(), "secret-token") {
		t.Fatal("metrics exposed raw URL")
	}
	var result struct {
		REST map[string]route
	}
	if err := json.Unmarshal(response.Body.Bytes(), &result); err != nil {
		t.Fatal(err)
	}
	values := result.REST["GET /profile/{id}"]
	if values.Requests != 1 || values.ServerErrors != 1 || values.Latency[len(bounds)-1] != 1 ||
		result.REST["GET unmatched"].ClientErrors != 1 {
		t.Fatalf("incorrect aggregates: %+v", result.REST)
	}
}
