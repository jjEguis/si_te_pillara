package api_test

import (
	"bytes"
	"crypto"
	"crypto/rand"
	"crypto/rsa"
	"encoding/json"
	"image/color"
	"io"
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

type avatarTransport func(*http.Request) (*http.Response, error)

func (f avatarTransport) RoundTrip(r *http.Request) (*http.Response, error) {
	return f(r)
}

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
	googlePhoto := avatarPNG(t, 5, color.RGBA{R: 214, A: 255})
	transport := avatarTransport(func(r *http.Request) (*http.Response, error) {
		if r.URL.Host != "lh3.googleusercontent.com" {
			t.Errorf("unexpected Google photo host %q", r.URL.Host)
		}
		if r.URL.Path == "/profile" {
			return &http.Response{StatusCode: http.StatusOK, Body: io.NopCloser(bytes.NewReader(googlePhoto))}, nil
		}
		return &http.Response{StatusCode: http.StatusFound, Header: http.Header{
			"Location": {"https://other.example.test/profile"},
		}, Body: http.NoBody}, nil
	})
	router.Handle("POST "+route, httpapi.RequestID(auth.New(db, dbgen.New(db)).GoogleLogin(verifier, transport)))
	router.Handle("/", existing)
	now := time.Now()
	token := func(subject, email, audience string, verified bool, expiry time.Time, picture ...any) string {
		t.Helper()
		values := map[string]any{
			"iss": issuer, "aud": audience, "sub": subject, "iat": now.Add(-time.Hour).Unix(),
			"exp": expiry.Unix(), "email": email, "email_verified": verified, "name": "Ana Google",
		}
		if len(picture) > 0 {
			values["picture"] = picture[0]
		}
		claims, err := json.Marshal(values)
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
	if first.HasAvatar || returning.HasAvatar {
		t.Fatal("old Google accounts without a picture should have no avatar")
	}
	const photoURL = "https://lh3.googleusercontent.com/profile"
	fresh := profile(login(token("photo", "photo@example.com", clientID, true, expiry, photoURL)))
	if !fresh.HasAvatar || fresh.HasUploadedAvatar {
		t.Fatal("a verified picture should be available on initial Google login")
	}

	withPicture := login(token("new", "renamed@example.com", clientID, true, expiry, photoURL))
	updated := profile(withPicture)
	if updated.ID != first.ID || !updated.HasAvatar {
		t.Fatal("existing Google account did not gain its picture on login")
	}
	access := read[session](t, withPicture).AccessToken
	path := "/v1/users/" + first.ID.String() + "/avatar"
	download := func() []byte {
		t.Helper()
		res := request(router, http.MethodGet, path, access, nil)
		status(t, res, http.StatusOK)
		return res.Body.Bytes()
	}
	original := download()
	status(t, uploadAvatar(t, router, access, avatarPNG(t, 5, color.RGBA{B: 214, A: 255})), http.StatusNoContent)
	if bytes.Equal(download(), original) {
		t.Fatal("uploaded avatar did not take priority over the picture")
	}
	status(t, request(router, http.MethodDelete, "/v1/me/avatar", access, nil), http.StatusNoContent)
	if !bytes.Equal(download(), original) {
		t.Fatal("removing the uploaded avatar did not restore the Google picture")
	}

	for _, unusable := range []any{
		nil, map[string]any{"url": photoURL}, "https://other.example.test/profile", "https://lh3.googleusercontent.com/missing",
	} {
		p := profile(login(token("new", "renamed@example.com", clientID, true, expiry, unusable)))
		if p.ID != first.ID || !p.HasAvatar || !bytes.Equal(download(), original) {
			t.Fatal("an unavailable picture should preserve the last verified photo")
		}
	}
	unavailable := profile(login(token("no-photo", "no-photo@example.com", clientID, true, expiry, "https://lh3.googleusercontent.com/missing")))
	if unavailable.HasAvatar {
		t.Fatal("an unavailable picture on the first login should use initials")
	}

}
