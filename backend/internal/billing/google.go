package billing

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log/slog"
	"net/http"
	"net/url"
	"os"
	"strconv"
	"strings"
	"time"

	"golang.org/x/oauth2"
	"golang.org/x/oauth2/google"
)

const androidPublisherScope = "https://www.googleapis.com/auth/androidpublisher"

// GoogleFromEnv configura el verificador con las variables del despliegue.
// Devuelve nil cuando la monetización no está configurada.
func GoogleFromEnv() Verifier {
	packageName := strings.TrimSpace(os.Getenv("GOOGLE_PLAY_PACKAGE_NAME"))
	credentials := strings.TrimSpace(os.Getenv("GOOGLE_PLAY_SERVICE_ACCOUNT_JSON"))
	if packageName == "" || credentials == "" {
		return nil
	}
	verifier, err := NewGoogleVerifier(context.Background(), packageName, credentials)
	if err != nil {
		slog.Warn("billing: could not configure Google Play verifier", "error", err)
		return nil
	}
	return verifier
}

// GoogleVerifier consulta la Android Publisher API con una cuenta de servicio.
type GoogleVerifier struct {
	packageName string
	endpoint    string
	client      *http.Client
	tokens      oauth2.TokenSource
}

func NewGoogleVerifier(ctx context.Context, packageName, credentialsJSON string) (*GoogleVerifier, error) {
	packageName = strings.TrimSpace(packageName)
	if packageName == "" {
		return nil, errors.New("missing Google Play package name")
	}
	credentials, err := google.CredentialsFromJSON(ctx, []byte(credentialsJSON), androidPublisherScope)
	if err != nil {
		return nil, err
	}
	return &GoogleVerifier{
		packageName: packageName,
		endpoint:    "https://androidpublisher.googleapis.com",
		client:      &http.Client{Timeout: 10 * time.Second},
		tokens:      credentials.TokenSource,
	}, nil
}

type productPurchase struct {
	PurchaseState        int    `json:"purchaseState"`
	AcknowledgementState int    `json:"acknowledgementState"`
	OrderID              string `json:"orderId"`
	PurchaseTimeMillis   string `json:"purchaseTimeMillis"`
}

func (v *GoogleVerifier) Verify(ctx context.Context, productID, token string) (Purchase, error) {
	var body productPurchase
	if err := v.do(ctx, http.MethodGet, v.purchaseURL(productID, token), nil, &body); err != nil {
		return Purchase{}, err
	}
	purchased := time.Time{}
	if millis, err := strconv.ParseInt(body.PurchaseTimeMillis, 10, 64); err == nil && millis > 0 {
		purchased = time.UnixMilli(millis).UTC()
	}
	return Purchase{
		ProductID:    productID,
		State:        PurchaseState(body.PurchaseState),
		Acknowledged: body.AcknowledgementState == 1,
		OrderID:      body.OrderID,
		PurchasedAt:  purchased,
	}, nil
}

func (v *GoogleVerifier) Acknowledge(ctx context.Context, productID, token string) error {
	return v.do(ctx, http.MethodPost, v.purchaseURL(productID, token)+":acknowledge", strings.NewReader("{}"), nil)
}

func (v *GoogleVerifier) purchaseURL(productID, token string) string {
	return fmt.Sprintf(
		"%s/androidpublisher/v3/applications/%s/purchases/products/%s/tokens/%s",
		strings.TrimRight(v.endpoint, "/"),
		url.PathEscape(v.packageName),
		url.PathEscape(productID),
		url.PathEscape(token),
	)
}

func (v *GoogleVerifier) do(ctx context.Context, method, target string, body io.Reader, dest any) error {
	token, err := v.tokens.Token()
	if err != nil {
		return fmt.Errorf("%w: could not obtain access token", ErrUnavailable)
	}
	request, err := http.NewRequestWithContext(ctx, method, target, body)
	if err != nil {
		return fmt.Errorf("%w: could not build request", ErrUnavailable)
	}
	request.Header.Set("Authorization", "Bearer "+token.AccessToken)
	if body != nil {
		request.Header.Set("Content-Type", "application/json")
	}
	response, err := v.client.Do(request)
	if err != nil {
		return fmt.Errorf("%w: could not reach Google Play", ErrUnavailable)
	}
	defer response.Body.Close()
	switch {
	case response.StatusCode == http.StatusNotFound:
		_, _ = io.Copy(io.Discard, response.Body)
		return ErrInvalidPurchase
	case response.StatusCode >= 200 && response.StatusCode < 300:
		if dest == nil {
			_, _ = io.Copy(io.Discard, response.Body)
			return nil
		}
		return json.NewDecoder(io.LimitReader(response.Body, 1<<20)).Decode(dest)
	default:
		_, _ = io.Copy(io.Discard, response.Body)
		return fmt.Errorf("%w: Google Play returned %d", ErrUnavailable, response.StatusCode)
	}
}
