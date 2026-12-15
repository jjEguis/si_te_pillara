package billing

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/google/uuid"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/database/dbgen"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/httpapi"
)

const product = "premium_lifetime"

type fakeStore struct {
	entitlement    dbgen.GetPremiumEntitlementRow
	entitlementErr error
	owner          uuid.UUID
	ownerErr       error
	upserted       *dbgen.UpsertPremiumEntitlementParams
}

func (s *fakeStore) GetPremiumEntitlement(context.Context, uuid.UUID) (dbgen.GetPremiumEntitlementRow, error) {
	return s.entitlement, s.entitlementErr
}

func (s *fakeStore) GetPremiumOwner(context.Context, string) (uuid.UUID, error) {
	return s.owner, s.ownerErr
}

func (s *fakeStore) UpsertPremiumEntitlement(_ context.Context, arg dbgen.UpsertPremiumEntitlementParams) error {
	s.upserted = &arg
	return nil
}

type fakeVerifier struct {
	purchase     Purchase
	verifyErr    error
	ackErr       error
	acknowledged bool
}

func (f *fakeVerifier) Verify(context.Context, string, string) (Purchase, error) {
	return f.purchase, f.verifyErr
}

func (f *fakeVerifier) Acknowledge(context.Context, string, string) error {
	f.acknowledged = true
	return f.ackErr
}

func verifyRequest(handler Handler, userID uuid.UUID, body string) *httptest.ResponseRecorder {
	request := httptest.NewRequest(http.MethodPost, "/v1/billing/google/verify", strings.NewReader(body))
	request.Header.Set("Content-Type", "application/json")
	request = httpapi.WithIdentity(request, httpapi.Identity{UserID: userID})
	recorder := httptest.NewRecorder()
	handler.VerifyGoogle(recorder, request)
	return recorder
}

func entitlementRequest(handler Handler, userID uuid.UUID) *httptest.ResponseRecorder {
	request := httptest.NewRequest(http.MethodGet, "/v1/entitlements/me", nil)
	request = httpapi.WithIdentity(request, httpapi.Identity{UserID: userID})
	recorder := httptest.NewRecorder()
	handler.Get(recorder, request)
	return recorder
}

func decode[T any](t *testing.T, recorder *httptest.ResponseRecorder) T {
	t.Helper()
	var value T
	if err := json.Unmarshal(recorder.Body.Bytes(), &value); err != nil {
		t.Fatal(err)
	}
	return value
}

func TestGetEntitlement(t *testing.T) {
	userID := uuid.New()
	verified := time.Now().UTC().Truncate(time.Second)
	tests := []struct {
		name  string
		store fakeStore
		want  Entitlement
	}{
		{name: "sin compra", store: fakeStore{entitlementErr: sql.ErrNoRows}, want: Entitlement{}},
		{
			name: "revocada",
			store: fakeStore{entitlement: dbgen.GetPremiumEntitlementRow{
				ProductID: product, Status: "revoked", VerifiedAt: verified,
			}},
			want: Entitlement{},
		},
		{
			name: "activa",
			store: fakeStore{entitlement: dbgen.GetPremiumEntitlementRow{
				ProductID: product, Status: "active", VerifiedAt: verified,
			}},
			want: Entitlement{Premium: true, ProductID: product, Status: "active", VerifiedAt: &verified},
		},
	}
	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			recorder := entitlementRequest(Handler{Store: &test.store}, userID)
			if recorder.Code != http.StatusOK {
				t.Fatalf("expected 200, got %d", recorder.Code)
			}
			got := decode[Entitlement](t, recorder)
			if got.Premium != test.want.Premium || got.ProductID != test.want.ProductID || got.Status != test.want.Status {
				t.Fatalf("unexpected entitlement %+v", got)
			}
			if (got.VerifiedAt == nil) != (test.want.VerifiedAt == nil) {
				t.Fatalf("unexpected verifiedAt %+v", got.VerifiedAt)
			}
		})
	}
}

func TestVerifyGoogle(t *testing.T) {
	userID := uuid.New()
	validBody := `{"productId":"` + product + `","purchaseToken":"tok-1"}`
	tests := []struct {
		name       string
		body       string
		store      *fakeStore
		verifier   *fakeVerifier
		wantStatus int
		wantUpsert bool
		wantAck    bool
	}{
		{
			name:       "compra válida",
			body:       validBody,
			store:      &fakeStore{ownerErr: sql.ErrNoRows},
			verifier:   &fakeVerifier{purchase: Purchase{ProductID: product, State: Purchased, Acknowledged: true}},
			wantStatus: http.StatusOK,
			wantUpsert: true,
		},
		{
			name:       "compra sin confirmar",
			body:       validBody,
			store:      &fakeStore{ownerErr: sql.ErrNoRows},
			verifier:   &fakeVerifier{purchase: Purchase{ProductID: product, State: Purchased}},
			wantStatus: http.StatusOK,
			wantUpsert: true,
			wantAck:    true,
		},
		{
			name:       "no se pudo confirmar",
			body:       validBody,
			store:      &fakeStore{},
			verifier:   &fakeVerifier{purchase: Purchase{State: Purchased}, ackErr: errors.New("boom")},
			wantStatus: http.StatusBadGateway,
			wantAck:    true,
		},
		{
			name:       "compra pendiente",
			body:       validBody,
			store:      &fakeStore{},
			verifier:   &fakeVerifier{purchase: Purchase{State: Pending, Acknowledged: true}},
			wantStatus: http.StatusConflict,
		},
		{
			name:       "token inválido para Google",
			body:       validBody,
			store:      &fakeStore{},
			verifier:   &fakeVerifier{verifyErr: ErrInvalidPurchase},
			wantStatus: http.StatusBadRequest,
		},
		{
			name:       "token de otra cuenta",
			body:       validBody,
			store:      &fakeStore{owner: uuid.New()},
			verifier:   &fakeVerifier{purchase: Purchase{State: Purchased, Acknowledged: true}},
			wantStatus: http.StatusConflict,
		},
		{
			name:       "otro producto",
			body:       `{"productId":"otro","purchaseToken":"tok-1"}`,
			store:      &fakeStore{},
			verifier:   &fakeVerifier{purchase: Purchase{State: Purchased, Acknowledged: true}},
			wantStatus: http.StatusBadRequest,
		},
		{
			name:       "token vacío",
			body:       `{"productId":"` + product + `","purchaseToken":"  "}`,
			store:      &fakeStore{},
			verifier:   &fakeVerifier{purchase: Purchase{State: Purchased, Acknowledged: true}},
			wantStatus: http.StatusBadRequest,
		},
	}
	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			handler := Handler{Store: test.store, Verifier: test.verifier, ProductID: product}
			recorder := verifyRequest(handler, userID, test.body)
			if recorder.Code != test.wantStatus {
				t.Fatalf("expected %d, got %d: %s", test.wantStatus, recorder.Code, recorder.Body)
			}
			if (test.store.upserted != nil) != test.wantUpsert {
				t.Fatalf("upsert: want %v, got %+v", test.wantUpsert, test.store.upserted)
			}
			if test.verifier.acknowledged != test.wantAck {
				t.Fatalf("ack: want %v, got %v", test.wantAck, test.verifier.acknowledged)
			}
		})
	}
}

func TestVerifyGoogleDisabled(t *testing.T) {
	recorder := verifyRequest(Handler{Store: &fakeStore{}, ProductID: product}, uuid.New(), `{"productId":"`+product+`","purchaseToken":"tok-1"}`)
	if recorder.Code != http.StatusServiceUnavailable {
		t.Fatalf("expected 503, got %d", recorder.Code)
	}
}
