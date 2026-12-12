package catalog

import (
	"context"
	"database/sql"
	"errors"
	"net/http"

	"github.com/go-chi/chi/v5"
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
	Premium       bool      `json:"premium"`
	PreviewCount  int32     `json:"previewCount"`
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

type Option struct {
	ID    uuid.UUID `json:"id"`
	Label string    `json:"label"`
}

type Question struct {
	ID               uuid.UUID `json:"id"`
	Type             string    `json:"type"`
	Prompt           string    `json:"prompt"`
	PredictionPrompt string    `json:"predictionPrompt,omitempty"`
	Options          []Option  `json:"options,omitempty"`
}

type CategoryDetail struct {
	Slug         string `json:"slug"`
	Title        string `json:"title"`
	Description  string `json:"description"`
	Premium      bool   `json:"premium"`
	PreviewCount int32  `json:"previewCount"`
}

type Catalog struct {
	Category  CategoryDetail `json:"category"`
	Questions []Question     `json:"questions"`
	Preview   bool           `json:"preview"`
}

// Get entrega el catálogo público: completo para categorías gratuitas y la
// muestra diaria para las premium.
func (h Handler) Get(w http.ResponseWriter, r *http.Request) {
	category, ok := h.category(w, r)
	if !ok {
		return
	}
	questions, err := h.questions(r.Context(), category.Slug)
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	preview := category.Premium
	if preview && int(category.PreviewCount) < len(questions) {
		questions = questions[:category.PreviewCount]
	}
	w.Header().Set("Cache-Control", "public, max-age=300, stale-while-revalidate=86400")
	httpapi.JSON(w, http.StatusOK, Catalog{
		Category: CategoryDetail{
			Slug: category.Slug, Title: category.Title, Description: category.Description,
			Premium: category.Premium, PreviewCount: category.PreviewCount,
		},
		Questions: questions,
		Preview:   preview,
	})
}

// Mine entrega el catálogo completo a una cuenta con sesión y, si la
// categoría es premium, con el Plan de por vida activo.
func (h Handler) Mine(w http.ResponseWriter, r *http.Request) {
	category, ok := h.category(w, r)
	if !ok {
		return
	}
	if category.Premium {
		premium, err := h.Queries.HasActivePremium(r.Context(), httpapi.User(r).UserID)
		if err != nil {
			httpapi.Internal(w, r, err)
			return
		}
		if !premium {
			httpapi.Error(w, r, http.StatusForbidden, "PREMIUM_REQUIRED", "Esta categoría requiere el Plan Premium.")
			return
		}
	}
	questions, err := h.questions(r.Context(), category.Slug)
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	w.Header().Set("Cache-Control", "no-store")
	httpapi.JSON(w, http.StatusOK, Catalog{
		Category: CategoryDetail{
			Slug: category.Slug, Title: category.Title, Description: category.Description,
			Premium: category.Premium, PreviewCount: category.PreviewCount,
		},
		Questions: questions,
		Preview:   false,
	})
}

func (h Handler) category(w http.ResponseWriter, r *http.Request) (dbgen.GetCategoryRow, bool) {
	category, err := h.Queries.GetCategory(r.Context(), chi.URLParam(r, "slug"))
	if errors.Is(err, sql.ErrNoRows) {
		httpapi.Error(w, r, http.StatusNotFound, "CATEGORY_NOT_FOUND", "No encontramos esa categoría.")
		return category, false
	}
	if err != nil {
		httpapi.Internal(w, r, err)
		return category, false
	}
	return category, true
}

func (h Handler) questions(ctx context.Context, slug string) ([]Question, error) {
	rows, err := h.Queries.ListQuestions(ctx, slug)
	if err != nil {
		return nil, err
	}
	optionRows, err := h.Queries.ListQuestionOptions(ctx, slug)
	if err != nil {
		return nil, err
	}
	options := make(map[uuid.UUID][]Option, len(rows))
	for _, row := range optionRows {
		options[row.QuestionID] = append(options[row.QuestionID], Option{ID: row.ID, Label: row.Label})
	}
	questions := make([]Question, 0, len(rows))
	for _, row := range rows {
		question := Question{
			ID: row.ID, Type: row.Type, Prompt: row.Prompt, Options: options[row.ID],
		}
		if row.PredictionPrompt.Valid {
			question.PredictionPrompt = row.PredictionPrompt.String
		}
		questions = append(questions, question)
	}
	return questions, nil
}
