package games

import (
	"errors"
	"net/http"
	"strconv"

	"github.com/go-chi/chi/v5"
	"github.com/google/uuid"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/httpapi"
)

func failure(w http.ResponseWriter, r *http.Request, err error) {
	var p *problem
	if errors.As(err, &p) {
		httpapi.Error(w, r, p.status, p.code, p.message)
		return
	}
	httpapi.Internal(w, r, err)
}

func (s Service) Bind(router chi.Router) {
	router.Post("/games", s.post)
	router.Get("/games", s.list)
	router.Get("/games/{id}", s.get)
	router.Post("/games/{id}/join", s.command("join"))
	router.Post("/games/{id}/cancel", s.command("cancel"))
	router.Post("/games/{id}/rematch", s.command("rematch"))
	for segment, action := range map[string]string{"answers": "answer", "validate": "validate", "ack": "ack"} {
		router.Post("/games/{id}/turns/{turnId}/"+segment, s.command(action))
	}
	router.Get("/statistics/me", s.stats)
}

func (s Service) post(w http.ResponseWriter, r *http.Request) {
	var in CreateInput
	if !httpapi.ReadJSON(w, r, &in) {
		return
	}
	result, err := s.Create(r.Context(), httpapi.User(r).UserID, in, r.Header.Get("Idempotency-Key"))
	if err != nil {
		failure(w, r, err)
		return
	}
	httpapi.JSON(w, http.StatusCreated, result)
}

func (s Service) get(w http.ResponseWriter, r *http.Request) {
	id, err := uuid.Parse(chi.URLParam(r, "id"))
	if err != nil {
		failure(w, r, missing)
		return
	}
	result, err := s.Get(r.Context(), httpapi.User(r).UserID, id)
	if err != nil {
		failure(w, r, err)
		return
	}
	httpapi.JSON(w, http.StatusOK, result)
}

func (s Service) command(action string) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		id, err := uuid.Parse(chi.URLParam(r, "id"))
		if err != nil {
			failure(w, r, missing)
			return
		}
		var c Command
		if action != "join" && action != "cancel" && action != "rematch" {
			c.TurnID, err = uuid.Parse(chi.URLParam(r, "turnId"))
			if err != nil {
				failure(w, r, closed)
				return
			}
		}
		key := r.Header.Get("Idempotency-Key")
		switch action {
		case "answer":
			var input struct {
				OptionID   *uuid.UUID `json:"optionId"`
				AnswerText *string    `json:"answerText"`
			}
			if !httpapi.ReadJSON(w, r, &input) {
				return
			}
			c.OptionID, c.AnswerText = input.OptionID, input.AnswerText
			if key == "" {
				failure(w, r, &problem{400, "IDEMPOTENCY_KEY_REQUIRED", "Envía una clave de reintento para confirmar tu respuesta."})
				return
			}
		case "validate":
			var input struct {
				Accepted *bool `json:"accepted"`
			}
			if !httpapi.ReadJSON(w, r, &input) {
				return
			}
			c.Accepted = input.Accepted
		}
		c.Action = action
		result, err := s.Change(r.Context(), httpapi.User(r).UserID, id, c, key)
		if err != nil {
			failure(w, r, err)
			return
		}
		httpapi.JSON(w, http.StatusOK, result)
	}
}

func (s Service) list(w http.ResponseWriter, r *http.Request) {
	q := r.URL.Query()
	limit := 20
	if parameter := q.Get("limit"); parameter != "" {
		var err error
		limit, err = strconv.Atoi(parameter)
		if err != nil {
			limit = 0
		}
	}
	result, err := s.List(r.Context(), httpapi.User(r).UserID, q.Get("status"), q.Get("cursor"), limit)
	if err != nil {
		failure(w, r, err)
		return
	}
	httpapi.JSON(w, http.StatusOK, result)
}

func (s Service) stats(w http.ResponseWriter, r *http.Request) {
	result, err := s.Statistics(r.Context(), httpapi.User(r).UserID)
	if err != nil {
		failure(w, r, err)
		return
	}
	httpapi.JSON(w, http.StatusOK, result)
}
