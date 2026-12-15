package api_test

import (
	"bytes"
	"encoding/json"
	"image/color"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/google/uuid"
	"github.com/gorilla/websocket"
	"github.com/jjEguis/si_te_pillara/backend/internal/api"
	"github.com/jjEguis/si_te_pillara/backend/internal/catalog"
	"github.com/jjEguis/si_te_pillara/backend/internal/games"
)

func remoteRequest(handler http.Handler, method, path, token, key string, body any) *httptest.ResponseRecorder {
	data, _ := json.Marshal(body)
	r := httptest.NewRequest(method, path, bytes.NewReader(data))
	r.Header.Set("Authorization", "Bearer "+token)
	r.Header.Set("Content-Type", "application/json")
	r.Header.Set("Idempotency-Key", key)
	w := httptest.NewRecorder()
	handler.ServeHTTP(w, r)
	return w
}

func TestRemoteGameWithPostgreSQL(t *testing.T) {
	db := testDatabase(t)
	restoreMixedHistoryForTest(t, db)
	h := api.New(db)
	a := register(t, h, "play-a@example.test").AccessToken
	b := register(t, h, "play-b@example.test").AccessToken
	outsider := register(t, h, "play-c@example.test").AccessToken
	status(t, uploadAvatar(t, h, a, avatarPNG(t, 5, color.RGBA{R: 214, A: 255})), http.StatusNoContent)
	code := invite(t, h, a)
	status(t, request(h, "POST", "/v1/couples/join", b, map[string]string{"code": code}), 200)
	srv := httptest.NewServer(h)
	defer srv.Close()
	socketURL := "ws" + strings.TrimPrefix(srv.URL, "http") + "/v1/realtime"
	failUpgrade := func(token string, want int) {
		t.Helper()
		c, response, err := websocket.DefaultDialer.Dial(socketURL, http.Header{"Authorization": {"Bearer " + token}})
		if c != nil {
			c.Close()
		}
		if response != nil {
			defer response.Body.Close()
		}
		if err == nil || response == nil || response.StatusCode != want {
			t.Fatalf("unexpected upgrade result: %v %v", response, err)
		}
	}
	failUpgrade("invalid", 401)
	ticketResponse := request(h, "POST", "/v1/realtime/tickets", b, nil)
	status(t, ticketResponse, 201)
	ticket := read[map[string]string](t, ticketResponse)["ticket"]
	dialer := websocket.Dialer{Subprotocols: []string{"pillara.v1", "ticket." + ticket}}
	ws, response, err := dialer.Dial(socketURL, http.Header{"Origin": {"http://localhost:8085"}})
	if err != nil {
		t.Fatalf("ticket upgrade: %v %v", response, err)
	}
	defer ws.Close()
	duplicate, response, err := dialer.Dial(socketURL, http.Header{"Origin": {"http://localhost:8085"}})
	if duplicate != nil {
		duplicate.Close()
	}
	if response != nil {
		defer response.Body.Close()
	}
	if err == nil || response == nil || response.StatusCode != 401 {
		t.Fatal("ticket was accepted twice")
	}

	catalogResponse := request(h, "GET", "/v1/categories", "", nil)
	category := read[struct{ Categories []catalog.Category }](t, catalogResponse).Categories[0]
	makeGame := func(token, key string) *httptest.ResponseRecorder {
		return remoteRequest(h, "POST", "/v1/games", token, key, games.CreateInput{
			CategoryID: category.ID, QuestionCount: 5, Mode: "competitive", QuestionType: "mixed",
		})
	}
	status(t, makeGame(outsider, "outsider-create"), 409)
	newGame := makeGame(a, "creation-key")
	status(t, newGame, 201)
	waiting := read[games.Snapshot](t, newGame)
	if players := read[struct{ Players []map[string]any }](t, newGame).Players; len(players) != 2 ||
		players[0]["hasAvatar"] != true || players[1]["hasAvatar"] == true {
		t.Fatalf("invalid participant avatars: %v", players)
	}
	if waiting.Status != "WAITING" || waiting.Turn != nil {
		t.Fatal("waiting game exposed a turn")
	}
	// Reconstruct the shape of a five-round invitation made before the phase migration.
	if _, err := db.ExecContext(t.Context(), `DELETE FROM turns WHERE game_id=$1 AND ordinal>=10`, waiting.GameID); err != nil {
		t.Fatal(err)
	}
	if _, err := db.ExecContext(t.Context(), `UPDATE games SET phase=NULL,category_selection=NULL,question_count=5 WHERE id=$1`, waiting.GameID); err != nil {
		t.Fatal(err)
	}
	status(t, makeGame(a, "creation-key"), 201)
	_ = ws.SetReadDeadline(time.Now().Add(3 * time.Second))
	var event map[string]any
	if err := ws.ReadJSON(&event); err != nil || event["gameId"] != waiting.GameID.String() || event["type"] != "game.invited" || len(event) != 3 {
		t.Fatalf("bad invite notification: %v %v", event, err)
	}
	path := "/v1/games/" + waiting.GameID.String()
	get := func(token string) games.Snapshot {
		t.Helper()
		response := request(h, "GET", path, token, nil)
		status(t, response, 200)
		return read[games.Snapshot](t, response)
	}
	status(t, request(h, "GET", path, outsider, nil), 404)
	status(t, remoteRequest(h, "POST", path+"/join", a, "own-game-join", nil), 403)
	status(t, remoteRequest(h, "POST", path+"/join", b, "paired-game-join", nil), 200)
	turn := get(a).Turn
	if turn.Role != "subject" || get(b).Turn.Role != "predictor" || turn.Type != "multiple" {
		t.Fatal("bad roles or mixed order")
	}
	command := func(turnID uuid.UUID, suffix, who, key string, data any) *httptest.ResponseRecorder {
		return remoteRequest(h, "POST", path+"/turns/"+turnID.String()+"/"+suffix, who, key, data)
	}
	choice := map[string]any{"optionId": turn.Options[0].ID}
	status(t, command(turn.ID, "answers", a, "answer-a-1", choice), 200)
	hidden := get(b).Turn
	if hidden.Reveal != nil || hidden.OwnAnswered || !hidden.PartnerAnswered {
		t.Fatal("the other answer was exposed")
	}
	status(t, command(turn.ID, "answers", a, "answer-a-1", choice), 200)
	status(t, command(turn.ID, "answers", a, "answer-a-1", map[string]any{"optionId": turn.Options[1].ID}), 409)
	status(t, command(turn.ID, "answers", b, "answer-b-1", choice), 200)
	snap := get(b)
	if snap.Turn.Reveal == nil || snap.Turn.Reveal.Accepted == nil || !*snap.Turn.Reveal.Accepted || snap.Players[1].Score != 1 {
		t.Fatal("one point was not awarded on reveal")
	}
	status(t, command(turn.ID, "ack", a, "ack-1-partner-a", nil), 200)
	status(t, command(turn.ID, "ack", b, "ack-1-partner-b", nil), 200)
	// Juega un turno completo con los dos jugadores.
	play := func() {
		t.Helper()
		snap := get(a)
		if snap.Turn == nil {
			t.Fatal("expected a turn")
		}
		current := snap.Turn
		subject, predictor := a, b
		if current.Role == "predictor" {
			subject, predictor = b, a
		}
		if current.Type == "open" {
			status(t, command(current.ID, "answers", subject, uuid.NewString(), map[string]string{"answerText": "Una respuesta"}), 200)
			status(t, command(current.ID, "answers", predictor, uuid.NewString(), map[string]string{"answerText": "Otra respuesta"}), 200)
			status(t, command(current.ID, "validate", subject, uuid.NewString(), map[string]bool{"accepted": false}), 200)
		} else {
			option := map[string]any{"optionId": current.Options[0].ID}
			status(t, command(current.ID, "answers", subject, uuid.NewString(), option), 200)
			status(t, command(current.ID, "answers", predictor, uuid.NewString(), option), 200)
		}
		status(t, command(current.ID, "ack", a, uuid.NewString(), nil), 200)
		status(t, command(current.ID, "ack", b, uuid.NewString(), nil), 200)
	}
	play()
	snap = get(a)
	if snap.Turn.Ordinal != 2 || snap.Turn.Type != "open" {
		t.Fatalf("unexpected turn after the mirror: %+v", snap.Turn)
	}
	free := snap.Turn
	both := concurrent(
		func() *httptest.ResponseRecorder {
			return command(free.ID, "answers", a, "answer-a-2", map[string]string{"answerText": "Un paseo"})
		},
		func() *httptest.ResponseRecorder {
			return command(free.ID, "answers", b, "answer-b-2", map[string]string{"answerText": "Salir a caminar"})
		},
	)
	for _, r := range both {
		status(t, r, 200)
	}
	status(t, command(free.ID, "ack", b, "ack-before-judge", nil), 409)
	status(t, command(free.ID, "validate", b, "judge-off-role", map[string]bool{"accepted": true}), 403)
	status(t, command(free.ID, "validate", a, "judge-good", map[string]bool{"accepted": true}), 200)
	for _, person := range []string{a, b} {
		status(t, command(free.ID, "ack", person, "ack-open-both", nil), 200)
	}
	h = api.New(db)
	snap = get(b)
	if snap.Turn.Ordinal != 3 || snap.Turn.Reveal != nil || snap.Players[1].Score != 2 {
		t.Fatalf("persisted state not recovered: %+v", snap)
	}
	for i := 0; i < 10 && get(a).Status != "COMPLETED"; i++ {
		play()
	}
	snap = get(a)
	if snap.Status != "COMPLETED" || snap.Turn != nil || snap.PlayedRounds != 5 {
		t.Fatalf("invalid terminal snapshot: %+v", snap)
	}
	score := request(h, "GET", "/v1/statistics/me", b, nil)
	status(t, score, 200)
	if got := read[games.Stats](t, score); got.Matches != 1 || got.Opportunities != 10 {
		t.Fatalf("invalid totals: %+v", got)
	}
	history := request(h, "GET", "/v1/games?status=completed&limit=1", a, nil)
	status(t, history, 200)
	if len(read[games.Page](t, history).Games) != 1 || strings.Contains(history.Body.String(), "Un paseo") {
		t.Fatal("invalid or non-private history")
	}
	var kept int
	if err := db.QueryRowContext(t.Context(), "SELECT count(*) FROM answers").Scan(&kept); err != nil || kept != 0 {
		t.Fatalf("terminal answers retained: %d %v", kept, err)
	}
	// Una revancha desde cualquiera de los dos lleva a ambos a la misma partida.
	firstRematch := remoteRequest(h, "POST", path+"/rematch", a, "rematch-a", nil)
	status(t, firstRematch, 200)
	again := read[games.Snapshot](t, firstRematch)
	if again.Status != "WAITING" || again.GameID == waiting.GameID {
		t.Fatalf("invalid rematch invitation: %+v", again)
	}
	secondRematch := remoteRequest(h, "POST", path+"/rematch", b, "rematch-b", nil)
	status(t, secondRematch, 200)
	if got := read[games.Snapshot](t, secondRematch); got.GameID != again.GameID || got.Status != "ACTIVE" || got.Turn == nil {
		t.Fatalf("players landed on different rematches: %+v vs %+v", got.GameID, again.GameID)
	}
	status(t, request(h, "DELETE", "/v1/couples/me", a, nil), 204)
	status(t, request(h, "GET", path, b, nil), 404)
	status(t, request(srv.Config.Handler, "POST", "/v1/auth/logout", b, nil), 204)
	_ = ws.SetReadDeadline(time.Now().Add(3 * time.Second))
	for {
		if _, _, err = ws.ReadMessage(); err != nil {
			break
		}
	}
	if e, ok := err.(interface{ Timeout() bool }); ok && e.Timeout() {
		t.Fatal("revoked socket remained open")
	}
}
