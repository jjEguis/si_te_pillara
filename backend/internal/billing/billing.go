package billing

import (
	"context"
	"database/sql"
	"errors"
	"net/http"
	"strings"
	"time"

	"github.com/google/uuid"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/database/dbgen"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/httpapi"
)

const googlePlay = "google_play"

var (
	ErrInvalidPurchase = errors.New("invalid purchase")
	ErrUnavailable     = errors.New("billing unavailable")
)

type PurchaseState int

const (
	Purchased PurchaseState = iota
	Canceled
	Pending
)

type Purchase struct {
	ProductID    string
	State        PurchaseState
	Acknowledged bool
	OrderID      string
	PurchasedAt  time.Time
}

// Verifier valida y confirma una compra contra la tienda.
type Verifier interface {
	Verify(ctx context.Context, productID, token string) (Purchase, error)
	Acknowledge(ctx context.Context, productID, token string) error
}

// Store es el acceso mínimo a los entitlements que necesita el handler.
type Store interface {
	GetPremiumEntitlement(ctx context.Context, userID uuid.UUID) (dbgen.GetPremiumEntitlementRow, error)
	GetPremiumOwner(ctx context.Context, purchaseToken string) (uuid.UUID, error)
	UpsertPremiumEntitlement(ctx context.Context, arg dbgen.UpsertPremiumEntitlementParams) error
}

type Handler struct {
	Store     Store
	Verifier  Verifier
	ProductID string
}

type Entitlement struct {
	Premium    bool       `json:"premium"`
	ProductID  string     `json:"productId,omitempty"`
	Status     string     `json:"status,omitempty"`
	VerifiedAt *time.Time `json:"verifiedAt,omitempty"`
}

func (h Handler) Get(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Cache-Control", "no-store")
	row, err := h.Store.GetPremiumEntitlement(r.Context(), httpapi.User(r).UserID)
	if errors.Is(err, sql.ErrNoRows) {
		httpapi.JSON(w, http.StatusOK, Entitlement{})
		return
	}
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	if row.Status != "active" {
		httpapi.JSON(w, http.StatusOK, Entitlement{})
		return
	}
	verified := row.VerifiedAt.UTC()
	httpapi.JSON(w, http.StatusOK, Entitlement{
		Premium: true, ProductID: row.ProductID, Status: row.Status, VerifiedAt: &verified,
	})
}

func (h Handler) VerifyGoogle(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Cache-Control", "no-store")
	productID := strings.TrimSpace(h.ProductID)
	if h.Verifier == nil || productID == "" {
		httpapi.Error(w, r, http.StatusServiceUnavailable, "BILLING_DISABLED", "Las compras no están disponibles en este momento.")
		return
	}
	var input struct {
		ProductID     string `json:"productId"`
		PurchaseToken string `json:"purchaseToken"`
	}
	if !httpapi.ReadJSON(w, r, &input) {
		return
	}
	token := strings.TrimSpace(input.PurchaseToken)
	if input.ProductID != productID || token == "" || len(token) > 4096 {
		httpapi.Error(w, r, http.StatusBadRequest, "INVALID_PURCHASE", "La compra no es válida para este producto.")
		return
	}
	ctx := r.Context()
	userID := httpapi.User(r).UserID

	purchase, err := h.Verifier.Verify(ctx, productID, token)
	if errors.Is(err, ErrInvalidPurchase) {
		httpapi.Error(w, r, http.StatusBadRequest, "INVALID_PURCHASE", "No pudimos validar la compra con Google Play.")
		return
	}
	if err != nil {
		httpapi.Error(w, r, http.StatusBadGateway, "BILLING_UNAVAILABLE", "No pudimos validar la compra. Inténtalo de nuevo.")
		return
	}
	if purchase.ProductID != "" && purchase.ProductID != productID {
		httpapi.Error(w, r, http.StatusBadRequest, "INVALID_PURCHASE", "La compra no es válida para este producto.")
		return
	}
	if purchase.State != Purchased {
		httpapi.Error(w, r, http.StatusConflict, "PURCHASE_NOT_COMPLETED", "La compra todavía no está completada.")
		return
	}
	if !purchase.Acknowledged {
		if err := h.Verifier.Acknowledge(ctx, productID, token); err != nil {
			httpapi.Error(w, r, http.StatusBadGateway, "BILLING_UNAVAILABLE", "No pudimos activar la compra. Inténtalo de nuevo.")
			return
		}
	}

	owner, err := h.Store.GetPremiumOwner(ctx, token)
	if err != nil && !errors.Is(err, sql.ErrNoRows) {
		httpapi.Internal(w, r, err)
		return
	}
	if err == nil && owner != userID {
		httpapi.Error(w, r, http.StatusConflict, "PURCHASE_LINKED", "Esta compra ya está vinculada a otra cuenta.")
		return
	}
	verified := time.Now().UTC()
	if err := h.Store.UpsertPremiumEntitlement(ctx, dbgen.UpsertPremiumEntitlementParams{
		UserID:        userID,
		Provider:      googlePlay,
		ProductID:     productID,
		PurchaseToken: token,
		VerifiedAt:    verified,
	}); err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	httpapi.JSON(w, http.StatusOK, Entitlement{
		Premium: true, ProductID: productID, Status: "active", VerifiedAt: &verified,
	})
}
