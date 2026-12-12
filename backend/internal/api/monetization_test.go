package api_test

import (
	"testing"

	"github.com/google/uuid"
	"github.com/jjEguis/si_te_pillara/backend/internal/api"
	"github.com/jjEguis/si_te_pillara/backend/internal/catalog"
	"github.com/jjEguis/si_te_pillara/backend/internal/users"
)

func TestMonetizationWithPostgreSQL(t *testing.T) {
	db := testDatabase(t)
	handler := api.New(db)

	t.Run("categorías públicas con muestra premium", func(t *testing.T) {
		response := request(handler, "GET", "/v1/categories", "", nil)
		status(t, response, 200)
		list := read[struct{ Categories []catalog.Category }](t, response)
		previews := map[string]int32{}
		for _, category := range list.Categories {
			if category.Premium {
				previews[category.Slug] = category.PreviewCount
			}
		}
		if len(previews) != 2 || previews["trick"] != 4 || previews["unfiltered"] != 3 {
			t.Fatalf("unexpected premium previews: %v", previews)
		}
	})

	t.Run("catálogo público y muestra", func(t *testing.T) {
		free := request(handler, "GET", "/v1/catalog/history", "", nil)
		status(t, free, 200)
		if free.Header().Get("Cache-Control") == "" {
			t.Fatal("public catalog must be cacheable")
		}
		freeCatalog := read[catalog.Catalog](t, free)
		if freeCatalog.Preview || len(freeCatalog.Questions) != 19 {
			t.Fatalf("unexpected free catalog: preview=%v questions=%d", freeCatalog.Preview, len(freeCatalog.Questions))
		}

		locked := request(handler, "GET", "/v1/catalog/trick", "", nil)
		status(t, locked, 200)
		lockedCatalog := read[catalog.Catalog](t, locked)
		if !lockedCatalog.Preview || !lockedCatalog.Category.Premium || len(lockedCatalog.Questions) != 4 {
			t.Fatalf("unexpected preview: %+v", lockedCatalog)
		}
		for _, question := range lockedCatalog.Questions {
			if question.ID == uuid.Nil || question.Prompt == "" || len(question.Options) != 4 {
				t.Fatalf("invalid preview question: %+v", question)
			}
		}

		status(t, request(handler, "GET", "/v1/catalog/missing", "", nil), 404)
	})

	t.Run("catálogo completo exige el plan", func(t *testing.T) {
		status(t, request(handler, "GET", "/v1/me/catalog/trick", "", nil), 401)

		session := register(t, handler, "premium@example.test")
		status(t, request(handler, "GET", "/v1/me/catalog/trick", session.AccessToken, nil), 403)

		me := request(handler, "GET", "/v1/me", session.AccessToken, nil)
		status(t, me, 200)
		profile := read[users.Profile](t, me)
		if _, err := db.ExecContext(t.Context(), `INSERT INTO premium_entitlements
			(user_id, provider, product_id, purchase_token, status, verified_at)
			VALUES ($1, 'google_play', 'premium_lifetime', 'test-token-1', 'active', now())`, profile.ID); err != nil {
			t.Fatal(err)
		}

		entitlement := request(handler, "GET", "/v1/entitlements/me", session.AccessToken, nil)
		status(t, entitlement, 200)
		if !read[struct {
			Premium bool `json:"premium"`
		}](t, entitlement).Premium {
			t.Fatal("expected premium entitlement")
		}

		full := request(handler, "GET", "/v1/me/catalog/trick", session.AccessToken, nil)
		status(t, full, 200)
		fullCatalog := read[catalog.Catalog](t, full)
		if fullCatalog.Preview || len(fullCatalog.Questions) != 32 {
			t.Fatalf("unexpected full catalog: preview=%v questions=%d", fullCatalog.Preview, len(fullCatalog.Questions))
		}
	})

	t.Run("billing deshabilitado sin credenciales", func(t *testing.T) {
		session := register(t, handler, "billing@example.test")
		response := request(handler, "POST", "/v1/billing/google/verify", session.AccessToken, map[string]string{
			"productId": "premium_lifetime", "purchaseToken": "tok-1",
		})
		status(t, response, 503)
	})
}
