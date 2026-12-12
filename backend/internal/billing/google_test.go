package billing

import (
	"context"
	"errors"
	"io"
	"net/http"
	"net/http/httptest"
	"testing"

	"golang.org/x/oauth2"
)

type errorTokenSource struct{}

func (errorTokenSource) Token() (*oauth2.Token, error) {
	return nil, errors.New("no token")
}

func testGoogleVerifier(endpoint string) *GoogleVerifier {
	return &GoogleVerifier{
		packageName: "com.example.app",
		endpoint:    endpoint,
		client:      http.DefaultClient,
		tokens:      oauth2.StaticTokenSource(&oauth2.Token{AccessToken: "test-token"}),
	}
}

func TestGoogleVerifierVerify(t *testing.T) {
	var path, authorization string
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		path = r.URL.Path
		authorization = r.Header.Get("Authorization")
		w.Header().Set("Content-Type", "application/json")
		_, _ = io.WriteString(w, `{"purchaseState":0,"acknowledgementState":1,"orderId":"GPA.1234","purchaseTimeMillis":"1700000000000"}`)
	}))
	defer server.Close()

	verifier := testGoogleVerifier(server.URL)
	verifier.client = server.Client()
	purchase, err := verifier.Verify(context.Background(), "premium_lifetime", "tok-123_abc.def")
	if err != nil {
		t.Fatal(err)
	}
	if path != "/androidpublisher/v3/applications/com.example.app/purchases/products/premium_lifetime/tokens/tok-123_abc.def" {
		t.Fatalf("unexpected path %q", path)
	}
	if authorization != "Bearer test-token" {
		t.Fatalf("unexpected authorization %q", authorization)
	}
	if purchase.State != Purchased || !purchase.Acknowledged || purchase.OrderID != "GPA.1234" {
		t.Fatalf("unexpected purchase %+v", purchase)
	}
	if purchase.PurchasedAt.IsZero() {
		t.Fatal("expected purchase time")
	}
}

func TestGoogleVerifierAcknowledge(t *testing.T) {
	var method, path, contentType string
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		method, path, contentType = r.Method, r.URL.Path, r.Header.Get("Content-Type")
		w.WriteHeader(http.StatusNoContent)
	}))
	defer server.Close()

	verifier := testGoogleVerifier(server.URL)
	verifier.client = server.Client()
	if err := verifier.Acknowledge(context.Background(), "premium_lifetime", "tok-1"); err != nil {
		t.Fatal(err)
	}
	if method != http.MethodPost || path != "/androidpublisher/v3/applications/com.example.app/purchases/products/premium_lifetime/tokens/tok-1:acknowledge" {
		t.Fatalf("unexpected request %s %s", method, path)
	}
	if contentType != "application/json" {
		t.Fatalf("unexpected content type %q", contentType)
	}
}

func TestGoogleVerifierErrors(t *testing.T) {
	tests := []struct {
		name   string
		status int
		want   error
	}{
		{name: "token desconocido", status: http.StatusNotFound, want: ErrInvalidPurchase},
		{name: "Google caído", status: http.StatusInternalServerError, want: ErrUnavailable},
		{name: "sin permiso", status: http.StatusForbidden, want: ErrUnavailable},
	}
	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
				w.WriteHeader(test.status)
			}))
			defer server.Close()
			verifier := testGoogleVerifier(server.URL)
			verifier.client = server.Client()
			_, err := verifier.Verify(context.Background(), "premium_lifetime", "tok-1")
			if !errors.Is(err, test.want) {
				t.Fatalf("expected %v, got %v", test.want, err)
			}
		})
	}
}

func TestGoogleVerifierWithoutToken(t *testing.T) {
	verifier := testGoogleVerifier("http://127.0.0.1:1")
	verifier.tokens = errorTokenSource{}
	if _, err := verifier.Verify(context.Background(), "premium_lifetime", "tok-1"); !errors.Is(err, ErrUnavailable) {
		t.Fatalf("expected ErrUnavailable, got %v", err)
	}
}
