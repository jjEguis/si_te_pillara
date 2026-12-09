package api_test

import (
	"bytes"
	"context"
	"crypto/hmac"
	"crypto/sha256"
	"database/sql"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"os"
	"slices"
	"strings"
	"testing"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/stdlib"
	"github.com/jjEguis/si_te_pillara/backend/internal/api"
	"github.com/jjEguis/si_te_pillara/backend/internal/catalog"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/database"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/tokens"
	"github.com/jjEguis/si_te_pillara/backend/internal/users"
)

const password = "contraseña ficticia para pruebas"
const testInviteCodeKey = "test-fixture-only-invitation-key-12345"

type session struct {
	AccessToken      string
	RefreshToken     string
	AccessExpiresAt  time.Time
	RefreshExpiresAt time.Time
}

func testDatabase(t *testing.T) *sql.DB {
	t.Helper()
	t.Setenv("INVITE_CODE_KEY", testInviteCodeKey)
	dsn := os.Getenv("TEST_DATABASE_URL")
	if dsn == "" {
		t.Skip("set TEST_DATABASE_URL to run PostgreSQL integration tests")
	}
	cfg, err := pgx.ParseConfig(dsn)
	if err != nil {
		t.Fatal("invalid TEST_DATABASE_URL")
	}
	root := stdlib.OpenDB(*cfg)
	t.Cleanup(func() { _ = root.Close() })

	ctx, cancel := context.WithTimeout(t.Context(), 30*time.Second)
	defer cancel()
	schema := "test_" + strings.ReplaceAll(uuid.NewString(), "-", "")
	if _, err := root.ExecContext(ctx, "CREATE SCHEMA "+schema); err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() {
		ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
		defer cancel()
		if _, err := root.ExecContext(ctx, "DROP SCHEMA "+schema+" CASCADE"); err != nil {
			t.Error(err)
		}
	})
	cfg.RuntimeParams["search_path"] = schema
	db := stdlib.OpenDB(*cfg)
	database.ConfigurePool(db)
	t.Cleanup(func() { _ = db.Close() })
	for range 2 {
		if err := database.Migrate(ctx, db); err != nil {
			t.Fatal(err)
		}
	}
	return db
}

func request(handler http.Handler, method, path, access string, input any) *httptest.ResponseRecorder {
	var body []byte
	if input != nil {
		body, _ = json.Marshal(input)
	}
	req := httptest.NewRequest(method, path, bytes.NewReader(body))
	if input != nil {
		req.Header.Set("Content-Type", "application/json")
	}
	if access != "" {
		req.Header.Set("Authorization", "Bearer "+access)
	}
	rec := httptest.NewRecorder()
	handler.ServeHTTP(rec, req)
	return rec
}

func status(t *testing.T, response *httptest.ResponseRecorder, want int) {
	t.Helper()
	if response.Code != want {
		t.Fatalf("expected %d, got %d: %s", want, response.Code, response.Body)
	}
	if response.Header().Get("X-Request-ID") == "" {
		t.Fatal("response missing X-Request-ID")
	}
}

func read[T any](t *testing.T, response *httptest.ResponseRecorder) T {
	t.Helper()
	var value T
	if err := json.Unmarshal(response.Body.Bytes(), &value); err != nil {
		t.Fatal(err)
	}
	return value
}

func register(t *testing.T, handler http.Handler, email string) session {
	t.Helper()
	response := request(handler, "POST", "/v1/auth/register", "", map[string]string{
		"email": email, "password": password, "displayName": "Ana",
	})
	status(t, response, 201)
	return read[session](t, response)
}

func invite(t *testing.T, handler http.Handler, access string) string {
	t.Helper()
	response := request(handler, "POST", "/v1/couples/invitations", access, nil)
	status(t, response, 201)
	result := read[struct {
		Code      string
		ExpiresAt time.Time
	}](t, response)
	if len(result.Code) != 6 || strings.IndexFunc(result.Code, func(r rune) bool {
		return !strings.ContainsRune("ABCDEFGHJKLMNPQRSTUVWXYZ23456789", r)
	}) >= 0 || !result.ExpiresAt.After(time.Now()) {
		t.Fatal("invalid invitation")
	}
	return result.Code
}

func concurrent(first, second func() *httptest.ResponseRecorder) [2]*httptest.ResponseRecorder {
	results := make(chan *httptest.ResponseRecorder, 2)
	go func() { results <- first() }()
	go func() { results <- second() }()
	return [2]*httptest.ResponseRecorder{<-results, <-results}
}

func restoreMixedHistoryForTest(t *testing.T, db *sql.DB) {
	t.Helper()
	_, err := db.ExecContext(t.Context(), `UPDATE questions q
		SET active = q.slug LIKE 'history-%'
		FROM categories c WHERE q.category_id = c.id AND c.slug = 'history'`)
	if err != nil {
		t.Fatal(err)
	}
}

func TestAPIWithPostgreSQL(t *testing.T) {
	db := testDatabase(t)
	handler := api.New(db)

	t.Run("health, readiness, and seeded catalog", func(t *testing.T) {
		status(t, request(handler, "GET", "/healthz", "", nil), 200)
		status(t, request(handler, "GET", "/readyz", "", nil), 200)
		response := request(handler, "GET", "/v1/categories", "", nil)
		status(t, response, 200)
		list := read[struct{ Categories []catalog.Category }](t, response)
		if len(list.Categories) != 6 || list.Categories[0].Slug != "history" {
			t.Fatal("unexpected categories")
		}
		counts := map[string]int{"history": 19, "knowledge": 60, "trick": 32, "future": 60, "unfiltered": 18, "connection": 15}
		for _, category := range list.Categories {
			if category.ID == uuid.Nil || category.OpenCount != 0 || int(category.MultipleCount) != counts[category.Slug] {
				t.Fatalf("invalid seed for %s", category.Slug)
			}
		}
		var invalid int
		err := db.QueryRowContext(t.Context(), `SELECT count(*) FROM questions q
			WHERE q.active AND (q.version <> 2 OR q.type <> 'multiple'
			OR (SELECT count(*) FROM question_options o WHERE o.question_id = q.id) <> 4)`).Scan(&invalid)
		if err != nil || invalid != 0 {
			t.Fatalf("active questions must use version 2 and have four options: %d, %v", invalid, err)
		}
		var historicalLabel string
		err = db.QueryRowContext(t.Context(), `SELECT o.label FROM question_options o
			JOIN questions q ON q.id = o.question_id
			WHERE q.slug = 'nh_002' AND q.version = 1 AND NOT q.active AND o.position = 1`).Scan(&historicalLabel)
		if err != nil || historicalLabel != "{otherPlayerName}" {
			t.Fatalf("historical options changed: %q, %v", historicalLabel, err)
		}
		var options int
		if err := db.QueryRowContext(t.Context(), "SELECT count(*) FROM question_options").Scan(&options); err != nil || options != 1842 {
			t.Fatalf("unexpected number of seeded options: %d, %v", options, err)
		}
	})

	t.Run("profiles, credentials, rotation and revocation", func(t *testing.T) {
		initial := register(t, handler, "  ANA@EXAMPLE.TEST  ")
		duplicate := request(handler, "POST", "/v1/auth/register", "", map[string]string{
			"email": "ana@example.test", "password": password, "displayName": "Otra",
		})
		status(t, duplicate, 409)
		status(t, request(handler, "GET", "/v1/me", "", nil), 401)
		response := request(handler, "GET", "/v1/me", initial.AccessToken, nil)
		status(t, response, 200)
		profile := read[users.Profile](t, response)
		if profile.Email != "ana@example.test" || profile.ID == uuid.Nil || profile.DisplayName != "Ana" {
			t.Fatalf("invalid profile: %+v", profile)
		}
		var access, refresh, credential []byte
		if err := db.QueryRowContext(t.Context(), `SELECT s.access_hash,s.refresh_hash,c.password_hash
FROM sessions s JOIN credentials c USING (user_id) WHERE s.user_id = $1`, profile.ID).Scan(&access, &refresh, &credential); err != nil {
			t.Fatal(err)
		}
		accessDigest := sha256.Sum256([]byte(initial.AccessToken))
		refreshDigest := sha256.Sum256([]byte(initial.RefreshToken))
		if !bytes.Equal(access, accessDigest[:]) || !bytes.Equal(refresh, refreshDigest[:]) || bytes.Contains(credential, []byte(password)) || len(credential) != 49 {
			t.Fatal("credentials and tokens must only be persisted as hashes")
		}
		status(t, request(handler, "PATCH", "/v1/me", initial.AccessToken, map[string]string{"email": "other@example.test"}), 400)
		response = request(handler, "PATCH", "/v1/me", initial.AccessToken, map[string]string{"displayName": "  Ana María  "})
		status(t, response, 200)
		if read[users.Profile](t, response).DisplayName != "Ana María" {
			t.Fatal("name was not updated")
		}
		for _, email := range []string{"ana@example.test", "missing@example.test"} {
			status(t, request(handler, "POST", "/v1/auth/login", "", map[string]string{
				"email": email, "password": "contraseña incorrecta",
			}), 401)
		}
		status(t, request(handler, "POST", "/v1/auth/login", "", map[string]string{
			"email": "ana@example.test", "password": password,
		}), 200)
		rotate := func() *httptest.ResponseRecorder {
			return request(handler, "POST", "/v1/auth/refresh", "", map[string]string{"refreshToken": initial.RefreshToken})
		}
		responses := concurrent(rotate, rotate)
		slices.SortFunc(responses[:], func(a, b *httptest.ResponseRecorder) int { return a.Code - b.Code })
		status(t, responses[0], 200)
		status(t, responses[1], 401)
		rotated := read[session](t, responses[0])
		if rotated.AccessToken == initial.AccessToken || rotated.RefreshToken == initial.RefreshToken ||
			!rotated.RefreshExpiresAt.Equal(initial.RefreshExpiresAt) {
			t.Fatal("session rotation did not issue a distinct pair within the original lifetime")
		}
		status(t, request(handler, "GET", "/v1/me", initial.AccessToken, nil), 401)
		status(t, request(handler, "GET", "/v1/me", rotated.AccessToken, nil), 200)
		rotatedDigest := sha256.Sum256([]byte(rotated.AccessToken))
		if _, err := db.ExecContext(t.Context(), "UPDATE sessions SET access_expires_at = now() - interval '1 second' WHERE access_hash = $1", rotatedDigest[:]); err != nil {
			t.Fatal(err)
		}
		status(t, request(handler, "GET", "/v1/me", rotated.AccessToken, nil), 401)
		response = request(handler, "POST", "/v1/auth/refresh", "", map[string]string{"refreshToken": rotated.RefreshToken})
		status(t, response, 200)
		fresh := read[session](t, response)
		status(t, request(handler, "POST", "/v1/auth/logout", fresh.AccessToken, nil), 204)
		status(t, request(handler, "GET", "/v1/me", fresh.AccessToken, nil), 401)
		status(t, request(handler, "POST", "/v1/auth/refresh", "", map[string]string{"refreshToken": fresh.RefreshToken}), 401)
	})

	t.Run("invitation expiry, replacement, authorization and concurrent use", func(t *testing.T) {
		owner := register(t, handler, "owner@example.test").AccessToken
		first := register(t, handler, "first@example.test").AccessToken
		second := register(t, handler, "second@example.test").AccessToken
		join := func(access, code string) *httptest.ResponseRecorder {
			return request(handler, "POST", "/v1/couples/join", access, map[string]string{"code": code})
		}
		status(t, request(handler, "POST", "/v1/couples/invitations", "", nil), 401)
		expired := invite(t, handler, owner)
		mac := hmac.New(sha256.New, []byte(testInviteCodeKey))
		mac.Write([]byte(expired))
		digest := mac.Sum(nil)
		if _, err := db.ExecContext(t.Context(), "UPDATE invitations SET expires_at = now() - interval '1 second' WHERE code_hash = $1", digest[:]); err != nil {
			t.Fatal(err)
		}
		status(t, join(first, expired), 404)
		previous := invite(t, handler, owner)
		code := invite(t, handler, owner)
		status(t, join(first, previous), 404)
		status(t, join("", code), 401)
		status(t, join(owner, code), 403)
		responses := concurrent(
			func() *httptest.ResponseRecorder { return join(first, "  "+strings.ToLower(code)+"  ") },
			func() *httptest.ResponseRecorder { return join(second, code) },
		)
		slices.SortFunc(responses[:], func(a, b *httptest.ResponseRecorder) int { return a.Code - b.Code })
		status(t, responses[0], 200)
		status(t, responses[1], 404)
		type pair struct {
			ID        uuid.UUID
			PartnerID uuid.UUID
		}
		fromJoin := read[pair](t, responses[0])
		a := request(handler, "GET", "/v1/couples/me", first, nil)
		winner, outsider := first, second
		if a.Code == 404 {
			winner, outsider = second, first
			a = request(handler, "GET", "/v1/couples/me", winner, nil)
		}
		status(t, a, 200)
		current := request(handler, "GET", "/v1/couples/me", owner, nil)
		status(t, current, 200)
		if other := read[pair](t, current); other.ID != fromJoin.ID || other.PartnerID == fromJoin.PartnerID ||
			read[pair](t, a).ID != fromJoin.ID {
			t.Fatal("both participants must see the same relationship and distinct partners")
		}
		status(t, request(handler, "DELETE", "/v1/couples/me", outsider, nil), 404)
		status(t, request(handler, "POST", "/v1/couples/invitations", owner, nil), 409)
		status(t, request(handler, "DELETE", "/v1/couples/me", winner, nil), 204)
		status(t, request(handler, "GET", "/v1/couples/me", owner, nil), 404)
		status(t, request(handler, "GET", "/v1/couples/me", winner, nil), 404)
		status(t, join(outsider, code), 404)
		status(t, join(outsider, invite(t, handler, owner)), 200)
	})
	t.Run("redeem a legacy invitation unchanged", func(t *testing.T) {
		owner := register(t, handler, "legacy-owner@example.test").AccessToken
		peer := register(t, handler, "legacy-peer@example.test").AccessToken
		profile := request(handler, "GET", "/v1/me", owner, nil)
		status(t, profile, 200)
		ownerID := read[struct{ ID uuid.UUID }](t, profile).ID
		code, digest := tokens.New(16)
		_, err := db.ExecContext(t.Context(), `WITH pending AS (
			INSERT INTO couples (status) VALUES ('pending') RETURNING id
		) INSERT INTO invitations (couple_id, created_by, code_hash, expires_at)
		SELECT id, $1, $2, now() + interval '1 minute' FROM pending`, ownerID, digest)
		if err != nil {
			t.Fatal(err)
		}
		status(t, request(handler, "POST", "/v1/couples/join", peer, map[string]string{"code": code}), 200)
	})

	t.Run("retry an invitation code collision", func(t *testing.T) {
		first := register(t, handler, "collision-first@example.test").AccessToken
		second := register(t, handler, "collision-second@example.test").AccessToken
		peer := register(t, handler, "collision-peer@example.test").AccessToken
		previous := invite(t, handler, first)
		_, err := db.ExecContext(t.Context(), `
			CREATE SEQUENCE invitation_insert_attempt;
			CREATE FUNCTION collide_once() RETURNS trigger LANGUAGE plpgsql AS $$
			BEGIN
				IF nextval('invitation_insert_attempt') = 1 THEN
					SELECT code_hash INTO NEW.code_hash FROM invitations LIMIT 1;
				END IF;
				RETURN NEW;
			END;
			$$;
			CREATE TRIGGER collide_once BEFORE INSERT ON invitations
			FOR EACH ROW EXECUTE FUNCTION collide_once();
		`)
		if err != nil {
			t.Fatal(err)
		}
		code := invite(t, handler, second)
		if code == previous {
			t.Fatal("collision retry must issue a distinct code")
		}
		var attempts int
		if err := db.QueryRowContext(t.Context(), "SELECT last_value FROM invitation_insert_attempt").Scan(&attempts); err != nil || attempts != 2 {
			t.Fatalf("expected one collision followed by a retry, got %d attempts: %v", attempts, err)
		}
		status(t, request(handler, "POST", "/v1/couples/join", peer, map[string]string{"code": code}), 200)
	})
}

func TestLoginRateLimit(t *testing.T) {
	handler := api.New(nil)
	for range 20 {
		status(t, request(handler, "POST", "/v1/auth/login", "", map[string]string{}), 401)
	}
	response := request(handler, "POST", "/v1/auth/login", "", map[string]string{})
	status(t, response, 429)
	if response.Header().Get("Retry-After") == "" {
		t.Fatal("rate limit response missing Retry-After")
	}
	err := read[struct {
		Error struct {
			Code      string
			RequestID string
		}
	}](t, response)
	if err.Error.Code != "RATE_LIMITED" || err.Error.RequestID != response.Header().Get("X-Request-ID") {
		t.Fatal("invalid error response")
	}
}
