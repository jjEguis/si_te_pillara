package catalog

import (
	"net/http"

	"github.com/google/uuid"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/database/dbgen"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/httpapi"
)

type Category struct {
	ID            uuid.UUID `json:"id"`
	Slug          string    `json:"slug"`
	Title         string    `json:"title"`
	Description   string    `json:"description"`
	OpenCount     int32     `json:"openCount"`
	MultipleCount int32     `json:"multipleCount"`
}

type Handler struct{ Queries *dbgen.Queries }

func (h Handler) List(w http.ResponseWriter, r *http.Request) {
	rows, err := h.Queries.ListCategories(r.Context())
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	categories := make([]Category, 0, len(rows))
	for _, row := range rows {
		categories = append(categories, Category(row))
	}
	httpapi.JSON(w, http.StatusOK, struct {
		Categories []Category `json:"categories"`
	}{Categories: categories})
}
