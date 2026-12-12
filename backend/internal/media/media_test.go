package media

import (
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/go-chi/chi/v5"
)

func get(t *testing.T, target string, headers map[string]string) *httptest.ResponseRecorder {
	t.Helper()
	router := chi.NewRouter()
	router.Get("/media/*", Handler{}.Get)
	request := httptest.NewRequest(http.MethodGet, target, nil)
	for name, value := range headers {
		request.Header.Set(name, value)
	}
	recorder := httptest.NewRecorder()
	router.ServeHTTP(recorder, request)
	return recorder
}

func TestGetVersionedMedia(t *testing.T) {
	response := get(t, "/media/categories/trick/v1/emblem.png", nil)
	if response.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d", response.Code)
	}
	if contentType := response.Header().Get("Content-Type"); contentType != "image/png" {
		t.Fatalf("unexpected content type %q", contentType)
	}
	if cache := response.Header().Get("Cache-Control"); cache != "public, max-age=2592000, immutable" {
		t.Fatalf("unexpected cache header %q", cache)
	}
	if response.Header().Get("ETag") == "" || response.Body.Len() == 0 {
		t.Fatal("expected body and ETag")
	}
}

func TestConditionalMedia(t *testing.T) {
	first := get(t, "/media/categories/trick/v1/emblem.png", nil)
	etag := first.Header().Get("ETag")
	second := get(t, "/media/categories/trick/v1/emblem.png", map[string]string{"If-None-Match": etag})
	if second.Code != http.StatusNotModified {
		t.Fatalf("expected 304, got %d", second.Code)
	}
}

func TestMissingMedia(t *testing.T) {
	for _, target := range []string{
		"/media/categories/trick/emblem.png",
		"/media/categories/trick/v1/missing.png",
		"/media/../AGENTS.md",
	} {
		if response := get(t, target, nil); response.Code != http.StatusNotFound {
			t.Fatalf("%s: expected 404, got %d", target, response.Code)
		}
	}
}
