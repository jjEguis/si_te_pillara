package media

import (
	"bytes"
	"crypto/sha256"
	"embed"
	"encoding/hex"
	"mime"
	"net/http"
	"path"
	"regexp"
	"strings"
	"time"

	"github.com/go-chi/chi/v5"
)

//go:embed files
var files embed.FS

// Solo se sirven rutas versionadas para poder cachearlas como inmutables.
var versioned = regexp.MustCompile(`(?:^|/)v[0-9]+/`)

type Handler struct{}

func (Handler) Get(w http.ResponseWriter, r *http.Request) {
	requested := strings.TrimPrefix(chi.URLParam(r, "*"), "/")
	clean := path.Clean("/" + requested)
	if clean == "/" || !versioned.MatchString(clean) {
		http.NotFound(w, r)
		return
	}
	data, err := files.ReadFile("files" + clean)
	if err != nil {
		http.NotFound(w, r)
		return
	}
	contentType := mime.TypeByExtension(path.Ext(clean))
	if contentType == "" {
		contentType = http.DetectContentType(data)
	}
	digest := sha256.Sum256(data)
	w.Header().Set("Content-Type", contentType)
	w.Header().Set("Cache-Control", "public, max-age=2592000, immutable")
	w.Header().Set("X-Content-Type-Options", "nosniff")
	w.Header().Set("ETag", `"`+hex.EncodeToString(digest[:16])+`"`)
	http.ServeContent(w, r, path.Base(clean), time.Time{}, bytes.NewReader(data))
}
