package api_test

import (
	"bytes"
	"context"
	"database/sql"
	"encoding/json"
	"fmt"
	"io"
	"net"
	"net/http"
	"net/http/httptest"
	"net/http/httputil"
	"net/url"
	"os"
	"slices"
	"strconv"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/google/uuid"
	"github.com/gorilla/websocket"
	"github.com/jjEguis/si_te_pillara/backend/internal/api"
	"github.com/jjEguis/si_te_pillara/backend/internal/games"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/httpapi"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/metrics"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/tokens"
)

type releaseResponse struct {
	snapshot games.Snapshot
	started  time.Time
	duration time.Duration
	err      error
}

type receipt struct {
	event games.Event
	at    time.Time
	err   error
}

type releasePair struct {
	tokens  [2]string
	streams [2]<-chan receipt
	game    games.Snapshot
}

func releaseTokens(ctx context.Context, db *sql.DB, index int) ([2]string, error) {
	var access [2]string
	ids := [2]uuid.UUID{uuid.New(), uuid.New()}
	tx, err := db.BeginTx(ctx, nil)
	if err != nil {
		return access, err
	}
	defer tx.Rollback()
	var couple uuid.UUID
	if err := tx.QueryRowContext(ctx, "INSERT INTO couples(status) VALUES('active') RETURNING id").Scan(&couple); err != nil {
		return access, err
	}
	for player, id := range ids {
		email := fmt.Sprintf("load-%d-%d@example.test", index, player)
		if _, err := tx.ExecContext(ctx, "INSERT INTO users(id,email,display_name) VALUES($1,$2,$3)", id, email, fmt.Sprintf("Jugador %d", player+1)); err != nil {
			return access, err
		}
		code, accessHash := tokens.New(32)
		_, refreshHash := tokens.New(32)
		access[player] = code
		if _, err := tx.ExecContext(ctx, `INSERT INTO sessions(user_id,access_hash,refresh_hash,access_expires_at,expires_at)
VALUES($1,$2,$3,now()+interval '1 hour',now()+interval '1 day')`, id, accessHash, refreshHash); err != nil {
			return access, err
		}
		if _, err := tx.ExecContext(ctx, "INSERT INTO couple_members(couple_id,user_id) VALUES($1,$2)", couple, id); err != nil {
			return access, err
		}
	}
	return access, tx.Commit()
}

func releaseCall(ctx context.Context, client *http.Client, method, path, access string, data any) releaseResponse {
	start := time.Now()
	body, err := json.Marshal(data)
	if err != nil {
		return releaseResponse{err: err}
	}
	request, err := http.NewRequestWithContext(ctx, method, path, bytes.NewReader(body))
	if err != nil {
		return releaseResponse{err: err}
	}
	request.Header.Set("Authorization", "Bearer "+access)
	request.Header.Set("Content-Type", "application/json")
	if method == http.MethodPost {
		request.Header.Set("Idempotency-Key", uuid.NewString())
	}
	response, err := client.Do(request)
	if err != nil {
		return releaseResponse{err: err}
	}
	defer response.Body.Close()
	if response.StatusCode != 200 && response.StatusCode != 201 {
		msg, _ := io.ReadAll(io.LimitReader(response.Body, 512))
		return releaseResponse{err: fmt.Errorf("%s %s: %d %s", method, path, response.StatusCode, msg)}
	}
	var snapshot games.Snapshot
	err = json.NewDecoder(response.Body).Decode(&snapshot)
	return releaseResponse{snapshot: snapshot, started: start, duration: time.Since(start), err: err}
}

func releaseSocket(t *testing.T, ctx context.Context, srv *httptest.Server, token string, index int) <-chan receipt {
	t.Helper()
	transport := srv.Client().Transport.(*http.Transport)
	bind := &net.Dialer{LocalAddr: &net.TCPAddr{IP: net.IPv4(127, 0, 0, byte(index+2))}}
	dialer := websocket.Dialer{TLSClientConfig: transport.TLSClientConfig.Clone(), NetDialContext: bind.DialContext}
	conn, response, err := dialer.DialContext(ctx, "wss"+strings.TrimPrefix(srv.URL, "https")+"/v1/realtime",
		http.Header{"Authorization": {"Bearer " + token}})
	if err != nil {
		if response != nil {
			response.Body.Close()
		}
		t.Fatalf("open WebSocket: %v", err)
	}
	t.Cleanup(func() { _ = conn.Close() })
	values := make(chan receipt, 64)
	go func() {
		defer close(values)
		for {
			var value receipt
			value.err = conn.ReadJSON(&value.event)
			value.at = time.Now()
			select {
			case values <- value:
			case <-ctx.Done():
				return
			}
			if value.err != nil {
				return
			}
		}
	}()
	return values
}

type pairMeasurements struct {
	rest, delivery []time.Duration
	err            error
}

func measurePair(ctx context.Context, client *http.Client, base string, pair releasePair) pairMeasurements {
	var output pairMeasurements
	wantUpdates := pair.game.QuestionCount * 4
	starts := make(map[int64]time.Time, wantUpdates)
	url := base + "/v1/games/" + pair.game.GameID.String()
	var views [2]games.Snapshot
	type playerResponse struct {
		index int
		releaseResponse
	}
	callBoth := func(method string, paths [2]string, bodies [2]any) error {
		results := make(chan playerResponse, 2)
		for i, token := range pair.tokens {
			go func() {
				results <- playerResponse{i, releaseCall(ctx, client, method, paths[i], token, bodies[i])}
			}()
		}
		var failure error
		for range 2 {
			result := <-results
			if result.err != nil {
				failure = result.err
				continue
			}
			output.rest = append(output.rest, result.duration)
			if method == http.MethodPost {
				starts[result.snapshot.Version] = result.started
			}
			views[result.index] = result.snapshot
		}
		return failure
	}
	refresh := func() error { return callBoth(http.MethodGet, [2]string{url, url}, [2]any{}) }
	for _, phase := range []string{"ANSWER", "PREDICT"} {
		if err := refresh(); err != nil {
			output.err = err
			return output
		}
		for range pair.game.QuestionCount {
			var paths [2]string
			var bodies [2]any
			for i, view := range views {
				if view.Phase != phase || view.Turn == nil || len(view.Turn.Options) == 0 {
					output.err = fmt.Errorf("missing current turn or options for %s", phase)
					return output
				}
				paths[i] = url + "/turns/" + view.Turn.ID.String() + "/answers"
				bodies[i] = map[string]uuid.UUID{"optionId": view.Turn.Options[0].ID}
			}
			if err := callBoth(http.MethodPost, paths, bodies); err != nil {
				output.err = err
				return output
			}
		}
	}
	if err := refresh(); err != nil {
		output.err = err
		return output
	}
	game := views[0]
	if game.Status != "COMPLETED" || game.PlayedRounds != pair.game.QuestionCount || !game.Tied || game.WinnerID != nil || len(starts) != wantUpdates {
		output.err = fmt.Errorf("incomplete match or unexpected version count: %s/%d", game.Status, len(starts))
		return output
	}
	wait := time.NewTimer(5 * time.Second)
	defer wait.Stop()
	for _, stream := range pair.streams {
		seen := make(map[int64]bool, len(starts))
		for len(seen) < len(starts) {
			select {
			case got, ok := <-stream:
				started, expected := starts[got.event.Version]
				if !ok || got.err != nil || !expected || seen[got.event.Version] || got.event.GameID != game.GameID || got.event.Type != "game.updated" {
					output.err = fmt.Errorf("invalid, duplicate, or missing WebSocket update: version %d (%v)", got.event.Version, got.err)
					return output
				}
				seen[got.event.Version] = true
				output.delivery = append(output.delivery, got.at.Sub(started))
			case <-wait.C:
				output.err = fmt.Errorf("timed out waiting for WebSocket updates: received %d of %d", len(seen), len(starts))
				return output
			case <-ctx.Done():
				output.err = ctx.Err()
				return output
			}
		}
	}
	return output
}

func percentile(values []time.Duration, n int) time.Duration {
	slices.Sort(values)
	return values[(len(values)*n+99)/100-1]
}

func TestReleaseLoad(t *testing.T) {
	if os.Getenv("LOAD_PAIRS") == "" {
		t.Skip("set LOAD_PAIRS=50 to run the isolated release load scenario")
	}
	count, err := strconv.Atoi(os.Getenv("LOAD_PAIRS"))
	if err != nil || count < 1 || count > 50 {
		t.Fatal("LOAD_PAIRS must be between 1 and 50")
	}
	db := testDatabase(t)
	ctx, cancel := context.WithTimeout(t.Context(), 2*time.Minute)
	defer cancel()
	recorder := &metrics.Recorder{}
	trust, err := httpapi.ProxyIP("127.0.0.1/32")
	if err != nil {
		t.Fatal(err)
	}
	upstream := httptest.NewServer(trust(api.NewObserved(db, recorder)))
	defer upstream.Close()
	target, err := url.Parse(upstream.URL)
	if err != nil {
		t.Fatal(err)
	}
	proxy := &httputil.ReverseProxy{Rewrite: func(r *httputil.ProxyRequest) {
		r.SetURL(target)
		host, _, _ := net.SplitHostPort(r.In.RemoteAddr)
		r.Out.Header.Set("X-Real-IP", host)
	}}
	srv := httptest.NewTLSServer(proxy)
	defer srv.Close()
	var category uuid.UUID
	if err := db.QueryRowContext(ctx, "SELECT id FROM categories ORDER BY position LIMIT 1").Scan(&category); err != nil {
		t.Fatal(err)
	}
	pairs := make([]releasePair, count)
	for i := range pairs {
		pair := &pairs[i]
		pair.tokens, err = releaseTokens(ctx, db, i)
		if err != nil {
			t.Fatal(err)
		}
		res := releaseCall(ctx, srv.Client(), http.MethodPost, srv.URL+"/v1/games", pair.tokens[0], games.CreateInput{
			CategoryID: category, QuestionType: "multiple",
		})
		if res.err != nil {
			t.Fatal(res.err)
		}
		res = releaseCall(ctx, srv.Client(), http.MethodPost, srv.URL+"/v1/games/"+res.snapshot.GameID.String()+"/join", pair.tokens[1], nil)
		if res.err != nil {
			t.Fatal(res.err)
		}
		pair.game = res.snapshot
		for player, token := range pair.tokens {
			pair.streams[player] = releaseSocket(t, ctx, srv, token, i)
		}
	}

	start := make(chan struct{})
	results := make(chan pairMeasurements, count)
	var ready sync.WaitGroup
	ready.Add(count)
	for _, pair := range pairs {
		go func() {
			ready.Done()
			<-start
			results <- measurePair(ctx, srv.Client(), srv.URL, pair)
		}()
	}
	ready.Wait()
	started := time.Now()
	close(start)
	var rest, events []time.Duration
	for range count {
		result := <-results
		if result.err != nil {
			t.Error(result.err)
		}
		rest = append(rest, result.rest...)
		events = append(events, result.delivery...)
	}
	if t.Failed() {
		return
	}
	if len(rest) != count*46 || len(events) != count*80 || recorder.Overloads.Load() != 0 {
		t.Fatalf("unexpected traffic counts: %d REST, %d WebSocket", len(rest), len(events))
	}
	rest95, events95 := percentile(rest, 95), percentile(events, 95)
	t.Logf("%d couples, %d sockets, %d REST (%s p95), %d WSS (%s p95), elapsed %s",
		count, count*2, len(rest), rest95.Round(time.Microsecond), len(events), events95.Round(time.Microsecond), time.Since(started).Round(time.Millisecond))
	if rest95 >= 300*time.Millisecond || events95 >= 500*time.Millisecond {
		t.Errorf("latency targets missed: REST %s, WSS %s", rest95, events95)
	}
}
