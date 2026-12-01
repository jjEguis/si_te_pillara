package api_test

import (
	"crypto"
	"crypto/rand"
	"crypto/rsa"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/coreos/go-oidc/v3/oidc"
	"github.com/coreos/go-oidc/v3/oidc/oidctest"
	"github.com/jjEguis/si_te_pillara/backend/internal/api"
	"github.com/jjEguis/si_te_pillara/backend/internal/auth"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/database/dbgen"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/httpapi"
	"github.com/jjEguis/si_te_pillara/backend/internal/users"
)

func TestGoogleAccounts(t *testing.T) {
	const issuer = "https://accounts.google.com"
	const clientID = "pillara-test.apps.googleusercontent.com"
	t.Setenv("GOOGLE_CLIENT_ID", "")
	db := testDatabase(t)
	existing := api.New(db)
	const route = "/v1/auth/google"
	status(t, request(existing, "POST", route, "", map[string]string{"idToken": "test"}), http.StatusServiceUnavailable)
	register(t, existing, "password@example.com")

	key, err := rsa.GenerateKey(rand.Reader, 2048)
	if err != nil {
		t.Fatal(err)
	}
	verifier := oidc.NewVerifier(issuer, &oidc.StaticKeySet{PublicKeys: []crypto.PublicKey{&key.PublicKey}}, &oidc.Config{ClientID: clientID})
	router := http.NewServeMux()
	router.Handle("POST "+route, httpapi.RequestID(auth.New(db, dbgen.New(db)).GoogleLogin(verifier)))
	router.Handle("/", existing)
	now := time.Now()
	token := func(subject, email, audience string, verified bool, expiry time.Time) string {
		t.Helper()
		claims, err := json.Marshal(map[string]any{
			"iss": issuer, "aud": audience, "sub": subject, "iat": now.Add(-time.Hour).Unix(),
			"exp": expiry.Unix(), "email": email, "email_verified": verified, "name": "Ana Google",
		})
		if err != nil {
			t.Fatal(err)
		}
		return oidctest.SignIDToken(key, "test", oidc.RS256, string(claims))
	}
	login := func(credential string) *httptest.ResponseRecorder {
		return request(router, "POST", route, "", map[string]string{"idToken": credential})
	}
	expiry := now.Add(time.Hour)
	status(t, login("invalid"), http.StatusUnauthorized)
	status(t, login(token("new", "google@example.com", "other-client", true, expiry)), http.StatusUnauthorized)
	status(t, login(token("new", "google@example.com", clientID, true, now.Add(-time.Minute))), http.StatusUnauthorized)
	status(t, login(token("new", "google@example.com", clientID, false, expiry)), http.StatusUnauthorized)
	status(t, login(token("other", "password@example.com", clientID, true, expiry)), http.StatusConflict)

	profile := func(response *httptest.ResponseRecorder) users.Profile {
		t.Helper()
		status(t, response, http.StatusOK)
		clientSession := read[session](t, response)
		me := request(router, "GET", "/v1/me", clientSession.AccessToken, nil)
		status(t, me, http.StatusOK)
		return read[users.Profile](t, me)
	}
	credential := token("new", "google@example.com", clientID, true, expiry)
	results := make(chan *httptest.ResponseRecorder, 2)
	for range 2 {
		go func() { results <- login(credential) }()
	}
	first, second := profile(<-results), profile(<-results)
	returning := profile(login(token("new", "renamed@example.com", clientID, true, expiry)))
	if first.ID != second.ID || first.ID != returning.ID || first.DisplayName != "Ana Google" {
		t.Fatalf("Google subject did not resolve to the same profile: %v, %v, %v", first, second, returning)
	}
	status(t, login(token("other", "google@example.com", clientID, true, expiry)), http.StatusConflict)
	status(t, request(router, "POST", "/v1/auth/login", "", map[string]string{
		"email": "google@example.com", "password": password,
	}), http.StatusUnauthorized)
}
