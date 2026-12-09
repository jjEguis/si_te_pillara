package users

import (
	"bytes"
	"context"
	"database/sql"
	"errors"
	"image"
	"image/jpeg"
	_ "image/png"
	"io"
	"mime"
	"net/http"
	"net/url"
	"strings"
	"time"

	"github.com/go-chi/chi/v5"
	"github.com/google/uuid"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/database/dbgen"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/httpapi"
)

const (
	maxAvatarBytes = 5 << 20
	maxAvatarSide  = 4096
	avatarSide     = 256
	uploadedAvatar = "upload"
	googleAvatar   = "google"
)

var (
	errAvatarTooLarge = errors.New("avatar too large")
	errInvalidAvatar  = errors.New("invalid avatar")
)

func normalizeAvatar(input io.Reader) ([]byte, error) {
	raw, err := io.ReadAll(io.LimitReader(input, maxAvatarBytes+1))
	if err != nil {
		return nil, err
	}
	if len(raw) > maxAvatarBytes {
		return nil, errAvatarTooLarge
	}

	reader := bytes.NewReader(raw)
	cfg, format, err := image.DecodeConfig(reader)
	if err != nil || (format != "jpeg" && format != "png") ||
		cfg.Width < 1 || cfg.Height < 1 || cfg.Width > maxAvatarSide || cfg.Height > maxAvatarSide {
		return nil, errInvalidAvatar
	}
	reader.Reset(raw)
	src, _, err := image.Decode(reader)
	if err != nil {
		return nil, errInvalidAvatar
	}
	bounds := src.Bounds()
	side := min(bounds.Dx(), bounds.Dy())
	left := bounds.Min.X + (bounds.Dx()-side)/2
	top := bounds.Min.Y + (bounds.Dy()-side)/2
	dst := image.NewRGBA(image.Rect(0, 0, avatarSide, avatarSide))
	for y := range avatarSide {
		sy := top + (2*y+1)*side/(2*avatarSide)
		for x := range avatarSide {
			sx := left + (2*x+1)*side/(2*avatarSide)
			dst.Set(x, y, src.At(sx, sy))
		}
	}
	var encoded bytes.Buffer
	if err := jpeg.Encode(&encoded, dst, &jpeg.Options{Quality: 85}); err != nil {
		return nil, err
	}
	return encoded.Bytes(), nil
}

func (h Handler) Avatar(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Cache-Control", "private, no-store")
	id, err := uuid.Parse(chi.URLParam(r, "id"))
	if err != nil {
		avatarNotFound(w, r)
		return
	}
	photo, err := h.Queries.GetVisibleAvatar(r.Context(), dbgen.GetVisibleAvatarParams{
		OwnerID: id, ViewerID: httpapi.User(r).UserID,
	})
	if errors.Is(err, sql.ErrNoRows) {
		avatarNotFound(w, r)
		return
	}
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	w.Header().Set("Content-Type", "image/jpeg")
	w.Header().Set("X-Content-Type-Options", "nosniff")
	_, _ = w.Write(photo)
}

func avatarNotFound(w http.ResponseWriter, r *http.Request) {
	httpapi.Error(w, r, http.StatusNotFound, "AVATAR_NOT_FOUND", "No encontramos esa foto de perfil.")
}

func (h Handler) UploadAvatar(w http.ResponseWriter, r *http.Request) {
	media, _, err := mime.ParseMediaType(r.Header.Get("Content-Type"))
	if err != nil || media != "multipart/form-data" {
		httpapi.Error(w, r, http.StatusUnsupportedMediaType, "UNSUPPORTED_MEDIA_TYPE", "Usa Content-Type multipart/form-data.")
		return
	}
	r.Body = http.MaxBytesReader(w, r.Body, maxAvatarBytes+(64<<10))
	photo, err := readAvatarForm(r)
	if err != nil {
		var tooLarge *http.MaxBytesError
		if errors.Is(err, errAvatarTooLarge) || errors.As(err, &tooLarge) {
			httpapi.Error(w, r, http.StatusRequestEntityTooLarge, "BODY_TOO_LARGE", "La foto supera el límite de 5 MiB.")
		} else {
			httpapi.Error(w, r, http.StatusBadRequest, "INVALID_AVATAR", "Elige una foto JPEG o PNG de hasta 4096 píxeles por lado.")
		}
		return
	}
	err = h.Queries.SaveAvatar(r.Context(), dbgen.SaveAvatarParams{
		UserID: httpapi.User(r).UserID, Source: uploadedAvatar, Image: photo,
	})
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

func readAvatarForm(r *http.Request) ([]byte, error) {
	form, err := r.MultipartReader()
	if err != nil {
		return nil, err
	}
	part, err := form.NextPart()
	if err != nil {
		return nil, err
	}
	if part.FormName() != "photo" || part.FileName() == "" {
		return nil, errInvalidAvatar
	}
	photo, err := normalizeAvatar(part)
	if err != nil {
		return nil, err
	}
	if _, err := form.NextPart(); !errors.Is(err, io.EOF) {
		if err != nil {
			return nil, err
		}
		return nil, errInvalidAvatar
	}
	return photo, nil
}

func (h Handler) DeleteAvatar(w http.ResponseWriter, r *http.Request) {
	err := h.Queries.DeleteAvatar(r.Context(), dbgen.DeleteAvatarParams{
		UserID: httpapi.User(r).UserID, Source: uploadedAvatar,
	})
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

func SaveGoogleAvatar(ctx context.Context, q *dbgen.Queries, transport http.RoundTripper, id uuid.UUID, picture string) error {
	photo := fetchGoogleAvatar(ctx, transport, picture)
	if photo == nil {
		return nil
	}
	return q.SaveAvatar(ctx, dbgen.SaveAvatarParams{UserID: id, Source: googleAvatar, Image: photo})
}

func fetchGoogleAvatar(ctx context.Context, transport http.RoundTripper, picture string) []byte {
	u, err := url.Parse(picture)
	if err != nil || u.Scheme != "https" || u.User != nil || u.Port() != "" ||
		!strings.HasSuffix(strings.ToLower(u.Hostname()), ".googleusercontent.com") {
		return nil
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, u.String(), nil)
	if err != nil {
		return nil
	}
	req.Header.Set("Accept", "image/jpeg, image/png")
	client := http.Client{
		Transport: transport,
		Timeout:   1500 * time.Millisecond,
		CheckRedirect: func(*http.Request, []*http.Request) error {
			return http.ErrUseLastResponse
		},
	}
	res, err := client.Do(req)
	if err != nil {
		return nil
	}
	defer res.Body.Close()
	if res.StatusCode != http.StatusOK {
		return nil
	}
	photo, _ := normalizeAvatar(res.Body)
	return photo
}
