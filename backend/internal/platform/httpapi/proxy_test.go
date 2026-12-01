package httpapi

import (
	"net/http"
	"net/http/httptest"
	"testing"
)

func TestProxyIP(t *testing.T) {
	wrap, err := ProxyIP("192.0.2.0/24")
	if err != nil {
		t.Fatal(err)
	}
	for _, tc := range []struct {
		peer, header, want string
	}{
		{"192.0.2.3:443", "203.0.113.7", "203.0.113.7:0"},
		{"198.51.100.3:443", "203.0.113.7", "198.51.100.3:443"},
		{"192.0.2.3:443", "203.0.113.7, 198.51.100.1", "192.0.2.3:443"},
	} {
		r := httptest.NewRequest("GET", "/", nil)
		r.RemoteAddr = tc.peer
		r.Header.Set("X-Real-IP", tc.header)
		wrap(http.HandlerFunc(func(_ http.ResponseWriter, r *http.Request) {
			if r.RemoteAddr != tc.want {
				t.Errorf("from %s: got %s, want %s", tc.peer, r.RemoteAddr, tc.want)
			}
		})).ServeHTTP(httptest.NewRecorder(), r)
	}
}
