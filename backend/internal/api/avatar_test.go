package api_test

import (
	"bytes"
	"image"
	"image/color"
	"image/jpeg"
	"image/png"
	"mime/multipart"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/jjEguis/si_te_pillara/backend/internal/api"
	"github.com/jjEguis/si_te_pillara/backend/internal/users"
)

func avatarPNG(t *testing.T, width int, shade color.RGBA) []byte {
	t.Helper()
	img := image.NewRGBA(image.Rect(0, 0, width, 2))
	img.SetRGBA(width/2, 1, shade)
	var body bytes.Buffer
	if err := png.Encode(&body, img); err != nil {
		t.Fatal(err)
	}
	return body.Bytes()
}

func uploadAvatar(t *testing.T, handler http.Handler, token string, photo []byte) *httptest.ResponseRecorder {
	t.Helper()
	var body bytes.Buffer
	form := multipart.NewWriter(&body)
	part, err := form.CreateFormFile("photo", "avatar.png")
	if err != nil {
		t.Fatal(err)
	}
	if _, err := part.Write(photo); err != nil {
		t.Fatal(err)
	}
	if err := form.Close(); err != nil {
		t.Fatal(err)
	}
	req := httptest.NewRequest(http.MethodPost, "/v1/me/avatar", &body)
	req.Header.Set("Content-Type", form.FormDataContentType())
	if token != "" {
		req.Header.Set("Authorization", "Bearer "+token)
	}
	rec := httptest.NewRecorder()
	handler.ServeHTTP(rec, req)
	return rec
}

func TestProfileAvatarWithPostgreSQL(t *testing.T) {
	db := testDatabase(t)
	handler := api.New(db)
	alba := register(t, handler, "alba-avatar@example.test").AccessToken
	partner := register(t, handler, "eva-avatar@example.test").AccessToken
	stranger := register(t, handler, "stranger-avatar@example.test").AccessToken
	profile := func(token string) users.Profile {
		res := request(handler, http.MethodGet, "/v1/me", token, nil)
		status(t, res, http.StatusOK)
		return read[users.Profile](t, res)
	}
	albaID := profile(alba).ID
	path := "/v1/users/" + albaID.String() + "/avatar"
	avatar := func(token string, want int) *httptest.ResponseRecorder {
		t.Helper()
		res := request(handler, http.MethodGet, path, token, nil)
		status(t, res, want)
		return res
	}

	avatar(alba, http.StatusNotFound)
	avatar("", http.StatusUnauthorized)
	photo := avatarPNG(t, 5, color.RGBA{R: 214, A: 255})
	status(t, uploadAvatar(t, handler, "", photo), http.StatusUnauthorized)
	status(t, uploadAvatar(t, handler, alba, photo), http.StatusNoContent)
	current := avatar(alba, http.StatusOK)
	if current.Header().Get("Content-Type") != "image/jpeg" || current.Header().Get("Cache-Control") != "private, no-store" {
		t.Fatalf("unexpected avatar headers: %v", current.Header())
	}
	cfg, err := jpeg.DecodeConfig(bytes.NewReader(current.Body.Bytes()))
	if err != nil || cfg.Width != 256 || cfg.Height != 256 {
		t.Fatalf("expected 256px square JPEG, got %+v (%v)", cfg, err)
	}
	avatar(stranger, http.StatusNotFound)

	status(t, uploadAvatar(t, handler, alba, []byte("invalid PNG")), http.StatusBadRequest)
	status(t, uploadAvatar(t, handler, alba, avatarPNG(t, 4097, color.RGBA{})), http.StatusBadRequest)
	status(t, uploadAvatar(t, handler, alba, make([]byte, 5*1024*1024+1)), http.StatusRequestEntityTooLarge)
	if after := avatar(alba, http.StatusOK); !bytes.Equal(after.Body.Bytes(), current.Body.Bytes()) {
		t.Fatal("invalid upload replaced the current avatar")
	}
	status(t, uploadAvatar(t, handler, alba, avatarPNG(t, 5, color.RGBA{B: 214, A: 255})), http.StatusNoContent)
	if after := avatar(alba, http.StatusOK); bytes.Equal(after.Body.Bytes(), current.Body.Bytes()) {
		t.Fatal("valid upload did not replace the previous avatar")
	}

	code := invite(t, handler, alba)
	status(t, request(handler, http.MethodPost, "/v1/couples/join", partner, map[string]string{"code": code}), http.StatusOK)
	avatar(partner, http.StatusOK)
	couple := request(handler, http.MethodGet, "/v1/couples/me", partner, nil)
	status(t, couple, http.StatusOK)
	link := read[map[string]any](t, couple)
	if link["partnerHasAvatar"] != true || link["partnerName"] != "Ana" || bytes.Contains(couple.Body.Bytes(), []byte("alba-avatar@example.test")) {
		t.Fatalf("invalid partner profile: %s", couple.Body)
	}

	renamed := request(handler, http.MethodPatch, "/v1/me", alba, map[string]string{"displayName": "Alba"})
	status(t, renamed, http.StatusOK)
	res := request(handler, http.MethodGet, "/v1/me", alba, nil)
	for _, view := range []*httptest.ResponseRecorder{renamed, res} {
		metadata := read[map[string]any](t, view)
		if metadata["hasAvatar"] != true || metadata["hasUploadedAvatar"] != true {
			t.Fatalf("invalid avatar metadata: %s", view.Body)
		}
	}

	status(t, request(handler, http.MethodDelete, "/v1/couples/me", partner, nil), http.StatusNoContent)
	avatar(partner, http.StatusNotFound)
	status(t, request(handler, http.MethodDelete, "/v1/me/avatar", alba, nil), http.StatusNoContent)
	status(t, request(handler, http.MethodDelete, "/v1/me/avatar", alba, nil), http.StatusNoContent)
	avatar(alba, http.StatusNotFound)

	status(t, uploadAvatar(t, handler, stranger, photo), http.StatusNoContent)
	strangerID := profile(stranger).ID
	if _, err := db.ExecContext(t.Context(), "DELETE FROM users WHERE id=$1", strangerID); err != nil {
		t.Fatal(err)
	}
	var stored int
	if err := db.QueryRowContext(t.Context(), "SELECT count(*) FROM user_avatars WHERE user_id=$1", strangerID).Scan(&stored); err != nil || stored != 0 {
		t.Fatalf("account deletion left %d avatars (%v)", stored, err)
	}
}
