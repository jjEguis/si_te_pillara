package httpapi

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log/slog"
	"mime"
	"net/http"

	"github.com/google/uuid"
)

type key int

const (
	requestID key = iota
	identity
)

type Identity struct {
	UserID     uuid.UUID
	SessionID  uuid.UUID
	AccessHash []byte
}

func WithIdentity(r *http.Request, user Identity) *http.Request {
	return r.WithContext(context.WithValue(r.Context(), identity, user))
}

func User(r *http.Request) Identity {
	user, _ := r.Context().Value(identity).(Identity)
	return user
}

func RequestID(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		id := uuid.NewString()
		w.Header().Set("X-Request-ID", id)
		w.Header().Set("Cache-Control", "no-store")
		next.ServeHTTP(w, r.WithContext(context.WithValue(r.Context(), requestID, id)))
	})
}

func JSON(w http.ResponseWriter, status int, body any) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.Header().Set("X-Content-Type-Options", "nosniff")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(body)
}

type errorDetail struct {
	Code      string `json:"code"`
	Message   string `json:"message"`
	RequestID string `json:"requestId"`
}

func Error(w http.ResponseWriter, r *http.Request, status int, code, message string) {
	id, _ := r.Context().Value(requestID).(string)
	JSON(w, status, struct {
		Error errorDetail `json:"error"`
	}{
		Error: errorDetail{Code: code, Message: message, RequestID: id},
	})
}

func Internal(w http.ResponseWriter, r *http.Request, err error) {
	slog.Error("request failed", "requestId", r.Context().Value(requestID), "errorType", fmt.Sprintf("%T", err))
	Error(w, r, http.StatusInternalServerError, "INTERNAL", "No pudimos completar la solicitud.")
}

func Unauthorized(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("WWW-Authenticate", "Bearer")
	Error(w, r, http.StatusUnauthorized, "UNAUTHORIZED", "La sesión o las credenciales no son válidas.")
}

func ReadJSON(w http.ResponseWriter, r *http.Request, dest any) bool {
	media, _, err := mime.ParseMediaType(r.Header.Get("Content-Type"))
	if err != nil || media != "application/json" {
		Error(w, r, http.StatusUnsupportedMediaType, "UNSUPPORTED_MEDIA_TYPE", "Usa Content-Type application/json.")
		return false
	}
	r.Body = http.MaxBytesReader(w, r.Body, 8<<10)
	decoder := json.NewDecoder(r.Body)
	decoder.DisallowUnknownFields()
	err = decoder.Decode(dest)
	if err == nil {
		var extra json.RawMessage
		err = decoder.Decode(&extra)
		if errors.Is(err, io.EOF) {
			return true
		}
	}
	var tooLarge *http.MaxBytesError
	if errors.As(err, &tooLarge) {
		Error(w, r, http.StatusRequestEntityTooLarge, "BODY_TOO_LARGE", "La solicitud supera el tamaño permitido.")
	} else {
		Error(w, r, http.StatusBadRequest, "INVALID_JSON", "Envía un objeto JSON válido.")
	}
	return false
}
