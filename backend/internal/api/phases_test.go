package api_test

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/google/uuid"
	"github.com/jjEguis/si_te_pillara/backend/internal/api"
	"github.com/jjEguis/si_te_pillara/backend/internal/catalog"
	"github.com/jjEguis/si_te_pillara/backend/internal/games"
)

func TestOnlinePhasesWithPostgreSQL(t *testing.T) {
	db := testDatabase(t)
	h := api.New(db)
	a := register(t, h, "phase-a@example.test").AccessToken
	b := register(t, h, "phase-b@example.test").AccessToken
	outsider := register(t, h, "phase-outside@example.test").AccessToken
	status(t, request(h, "POST", "/v1/couples/join", b, map[string]string{"code": invite(t, h, a)}), 200)
	category := read[struct{ Categories []catalog.Category }](t, request(h, "GET", "/v1/categories", "", nil)).Categories[0]
	created := remoteRequest(h, "POST", "/v1/games", a, "create-phases", games.CreateInput{
		CategoryID: category.ID, QuestionCount: 5, Mode: "casual", QuestionType: "mixed",
	})
	status(t, created, 201)
	game := read[games.Snapshot](t, created)
	if game.QuestionCount != 10 || game.Mode != "competitive" || game.Phase != "ANSWER" || game.Turn != nil {
		t.Fatalf("wrong initial game: %+v", game)
	}
	path := "/v1/games/" + game.GameID.String()
	status(t, request(h, "GET", path, outsider, nil), 404)
	status(t, remoteRequest(h, "POST", path+"/join", b, "join-phases", nil), 200)
	get := func(token string) games.Snapshot {
		t.Helper()
		response := request(h, "GET", path, token, nil)
		status(t, response, 200)
		if strings.Contains(response.Body.String(), "Respuesta privada") {
			t.Fatal("private answer leaked before reveal")
		}
		return read[games.Snapshot](t, response)
	}
	command := func(token string, turn *games.Turn, suffix, key string, body any) *httptest.ResponseRecorder {
		return remoteRequest(h, "POST", path+"/turns/"+turn.ID.String()+"/"+suffix, token, key, body)
	}
	answer := func(turn *games.Turn, option int) any {
		if turn.Type == "open" {
			return map[string]string{"answerText": "Respuesta privada"}
		}
		return map[string]uuid.UUID{"optionId": turn.Options[option].ID}
	}
	first, other := get(a), get(b)
	status(t, command(a, other.Turn, "answers", "wrong-phase-turn", answer(other.Turn, 0)), 409)
	firstAnswer := answer(first.Turn, 0)
	status(t, command(a, first.Turn, "answers", "first-answer", firstAnswer), 200)
	status(t, command(a, first.Turn, "answers", "first-answer", firstAnswer), 200)
	for i := 1; i < 10; i++ {
		g := get(a)
		if g.OwnProgress != i || g.PartnerProgress != 0 || g.Turn.Ordinal/2 != i || g.Turn.Reveal != nil {
			t.Fatalf("unexpected answer progress: %+v", g)
		}
		status(t, command(a, g.Turn, "answers", uuid.NewString(), answer(g.Turn, 0)), 200)
	}
	h = api.New(db)
	wait := get(a)
	if wait.Phase != "ANSWER" || wait.Turn != nil || wait.OwnProgress != 10 || wait.PartnerProgress != 0 {
		t.Fatalf("A should wait only after ten answers: %+v", wait)
	}
	listed := read[games.Page](t, request(h, "GET", "/v1/games", a, nil)).Games[0]
	if listed.OwnProgress != 10 || listed.PartnerProgress != 0 || listed.Phase != "ANSWER" {
		t.Fatalf("invalid resume card data: %+v", listed)
	}
	for range 10 {
		g := get(b)
		status(t, command(b, g.Turn, "answers", uuid.NewString(), answer(g.Turn, 0)), 200)
	}
	for _, player := range []string{a, b} {
		g := get(player)
		if g.Phase != "PREDICT" || g.Turn.Role != "predictor" || g.Turn.Reveal != nil || g.OwnProgress != 0 {
			t.Fatalf("prediction phase should start without revealing: %+v", g)
		}
	}
	for i := 0; i < 10; i++ {
		g := get(a)
		status(t, command(a, g.Turn, "answers", uuid.NewString(), answer(g.Turn, 0)), 200)
	}
	if g := get(a); g.Phase != "PREDICT" || g.Turn != nil || g.OwnProgress != 10 || g.PartnerProgress != 0 {
		t.Fatalf("A should wait after ten predictions: %+v", g)
	}
	for range 10 {
		g := get(b)
		status(t, command(b, g.Turn, "answers", uuid.NewString(), answer(g.Turn, 1)), 200)
	}
	for _, player := range []string{a, b} {
		for {
			res := request(h, "GET", path, player, nil)
			status(t, res, 200)
			g := read[games.Snapshot](t, res)
			if g.Turn == nil {
				break
			}
			if g.Phase != "REVIEW" || g.Turn.Type != "open" || g.Turn.Reveal == nil || g.PhaseTotal != 5 || g.Players[0].Score != 0 {
				t.Fatalf("wrong review visibility: %+v", g)
			}
			status(t, command(player, g.Turn, "validate", uuid.NewString(), map[string]bool{"accepted": player == b}), 200)
		}
	}
	res := request(h, "GET", path, a, nil)
	status(t, res, 200)
	final := read[games.Snapshot](t, res)
	if final.Phase != "RESULTS" || final.Status != "COMPLETED" || final.PlayedRounds != 10 || len(final.Details) != 20 ||
		final.Players[0].Score != 10 || final.Players[1].Score != 0 || final.WinnerID == nil || *final.WinnerID != final.Players[0].UserID || final.Tied {
		t.Fatalf("wrong final result: %+v", final)
	}
	if history := request(h, "GET", "/v1/games?status=completed", a, nil); strings.Contains(history.Body.String(), "Respuesta privada") {
		t.Fatal("answer leaked into game list")
	}
	if _, err := db.ExecContext(t.Context(), `UPDATE games SET completed_at=now()-interval '25 hours' WHERE id=$1`, game.GameID); err != nil {
		t.Fatal(err)
	}
	if g := get(a); len(g.Details) != 0 || g.Players[0].Score != 10 {
		t.Fatalf("expired details must be hidden without deleting score: %+v", g)
	}
	if err := games.PurgeExpiredResults(t.Context(), db); err != nil {
		t.Fatal(err)
	}
	var kept int
	if err := db.QueryRowContext(t.Context(), `SELECT count(*) FROM answers`).Scan(&kept); err != nil || kept != 0 {
		t.Fatalf("expired answers retained: %d %v", kept, err)
	}
}

func TestRouletteRotationAndSkip(t *testing.T) {
	db := testDatabase(t)
	h := api.New(db)
	a := register(t, h, "roulette-a@example.test").AccessToken
	b := register(t, h, "roulette-b@example.test").AccessToken
	status(t, request(h, "POST", "/v1/couples/join", b, map[string]string{"code": invite(t, h, a)}), 200)
	list := read[struct{ Categories []catalog.Category }](t, request(h, "GET", "/v1/categories", "", nil)).Categories
	spin := func(key string) games.Snapshot {
		t.Helper()
		response := remoteRequest(h, "POST", "/v1/games", a, key, map[string]string{"categorySelection": "roulette", "questionType": "multiple"})
		status(t, response, http.StatusCreated)
		return read[games.Snapshot](t, response)
	}
	first := spin("first-roulette")
	if retry := spin("first-roulette"); retry.GameID != first.GameID || retry.CategoryID != first.CategoryID {
		t.Fatal("a retry spun the wheel again")
	}
	manual := remoteRequest(h, "POST", "/v1/games", a, "manual-create", games.CreateInput{CategoryID: list[1].ID})
	status(t, manual, 201)
	seen := map[uuid.UUID]bool{first.CategoryID: true}
	for i := 1; i < len(list); i++ {
		g := spin(uuid.NewString())
		if seen[g.CategoryID] {
			t.Fatal("wheel repeated a category before finishing its rotation")
		}
		seen[g.CategoryID] = true
	}
	if again := spin("next-roulette"); again.CategoryID != first.CategoryID {
		t.Fatal("wheel did not prioritize the least recent category")
	}
	path := "/v1/games/" + first.GameID.String()
	status(t, remoteRequest(h, "POST", path+"/join", b, "join-roulette", nil), 200)
	get := func(player string) games.Snapshot {
		t.Helper()
		response := request(h, "GET", path, player, nil)
		status(t, response, 200)
		return read[games.Snapshot](t, response)
	}
	old := get(a)
	for range 10 {
		g := get(a)
		status(t, remoteRequest(h, "POST", path+"/turns/"+g.Turn.ID.String()+"/skip", a, uuid.NewString(), nil), 200)
	}
	if final := get(b); final.Status != "COMPLETED" || final.SkippedRounds != 10 || final.PlayedRounds != 0 || len(final.Details) != 0 || final.Version <= old.Version || final.WinnerID != nil || final.Tied {
		t.Fatalf("all skipped should end for both without a score: %+v", final)
	}
}
