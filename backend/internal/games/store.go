package games

import (
	"context"
	"database/sql"
	"encoding/base64"
	"errors"
	"strings"
	"time"

	"github.com/google/uuid"
)

type gameRow struct {
	Summary
	coupleID uuid.UUID
	current  int
}

type turnRow struct {
	id, question, subject, predictor uuid.UUID
	ordinal                          int
	status, kind, prompt, prediction string
	accepted                         *bool
}

func lockCouple(ctx context.Context, tx *sql.Tx, viewer uuid.UUID, gameID *uuid.UUID) (uuid.UUID, error) {
	query := `SELECT c.id FROM couples c JOIN couple_members m ON m.couple_id=c.id
WHERE c.status='active' AND m.active AND m.user_id=$1`
	args := []any{viewer}
	if gameID != nil {
		query += " AND c.id=(SELECT couple_id FROM games WHERE id=$2)"
		args = append(args, *gameID)
	}
	var id uuid.UUID
	err := tx.QueryRowContext(ctx, query+" FOR SHARE OF c", args...).Scan(&id)
	if errors.Is(err, sql.ErrNoRows) {
		if gameID != nil {
			return id, missing
		}
		return id, noCouple
	}
	return id, err
}

const selectGame = `SELECT g.id, g.category_id, c.title, g.created_by, g.mode, g.question_type,
g.question_count, g.status, g.version, g.created_at, g.completed_at, g.couple_id, g.current_turn,
COALESCE(g.phase,''), COALESCE(g.category_selection,'')
FROM games g JOIN categories c ON c.id=g.category_id`

func scanGame(row interface{ Scan(...any) error }) (gameRow, error) {
	var g gameRow
	err := row.Scan(&g.GameID, &g.CategoryID, &g.CategoryTitle, &g.CreatedBy, &g.Mode, &g.QuestionType,
		&g.QuestionCount, &g.Status, &g.Version, &g.CreatedAt, &g.CompletedAt, &g.coupleID, &g.current,
		&g.Phase, &g.CategorySelection)
	g.CreatedAt = g.CreatedAt.UTC()
	if g.CompletedAt != nil {
		utc := g.CompletedAt.UTC()
		g.CompletedAt = &utc
	}
	return g, err
}

func findGame(ctx context.Context, tx *sql.Tx, game, couple, viewer uuid.UUID, write bool) (gameRow, error) {
	lock := " FOR SHARE OF g"
	if write {
		lock = " FOR UPDATE OF g"
	}
	g, err := scanGame(tx.QueryRowContext(ctx, selectGame+
		" WHERE g.id=$1 AND g.couple_id=$2 AND EXISTS(SELECT 1 FROM game_players p WHERE p.game_id=g.id AND p.user_id=$3)"+lock, game, couple, viewer))
	if errors.Is(err, sql.ErrNoRows) {
		return g, missing
	}
	return g, err
}

const selectTurn = `SELECT t.id,t.question_id,t.subject_id,t.predictor_id,t.ordinal,t.status,
q.type,q.prompt,COALESCE(q.prediction_prompt,q.prompt),t.accepted FROM turns t JOIN questions q ON q.id=t.question_id`

func scanTurn(row *sql.Row) (turnRow, error) {
	var t turnRow
	err := row.Scan(
		&t.id, &t.question, &t.subject, &t.predictor, &t.ordinal, &t.status, &t.kind, &t.prompt, &t.prediction, &t.accepted)
	return t, err
}

func (t turnRow) names(players []Player, asPredictor bool) *strings.Replacer {
	respondent, other := "quien responde", "su pareja"
	for _, player := range players {
		switch player.UserID {
		case t.subject:
			respondent = player.DisplayName
		case t.predictor:
			other = player.DisplayName
		}
	}
	partner := other
	if asPredictor {
		partner = respondent
	}
	return strings.NewReplacer(
		"{partnerName}", partner,
		"{respondentName}", respondent,
		"{otherPlayerName}", other,
	)
}

func (t turnRow) view(asPredictor bool, names *strings.Replacer) Turn {
	prompt, role := t.prompt, "subject"
	if asPredictor {
		prompt, role = t.prediction, "predictor"
	}
	return Turn{
		ID: t.id, Ordinal: t.ordinal, Status: t.status, Type: t.kind,
		Prompt: names.Replace(prompt), Role: role,
	}
}

func getTurn(ctx context.Context, tx *sql.Tx, game uuid.UUID, ordinal int) (turnRow, error) {
	return scanTurn(tx.QueryRowContext(ctx, selectTurn+` WHERE t.game_id=$1 AND t.ordinal=$2`, game, ordinal))
}

func getPlayers(ctx context.Context, tx *sql.Tx, g gameRow) ([]Player, error) {
	rows, err := tx.QueryContext(ctx, `SELECT p.user_id,u.display_name,CASE WHEN $3 THEN COALESCE((
SELECT sum(e.delta) FROM score_events e JOIN turns t ON t.id=e.turn_id
	WHERE t.game_id=p.game_id AND e.user_id=p.user_id),0) ELSE 0 END,
EXISTS (SELECT 1 FROM user_avatars a WHERE a.user_id=p.user_id)
FROM game_players p JOIN users u ON u.id=p.user_id WHERE p.game_id=$1
ORDER BY (p.user_id=$2) DESC`, g.GameID, g.CreatedBy, g.Phase == "" || g.Status == completed)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	next := make([]Player, 0, 2)
	for rows.Next() {
		var p Player
		if err := rows.Scan(&p.UserID, &p.DisplayName, &p.Score, &p.HasAvatar); err != nil {
			return nil, err
		}
		next = append(next, p)
	}
	return next, rows.Err()
}

type savedAnswer struct {
	option *uuid.UUID
	text   *string
	label  string
}

func (a savedAnswer) display(names *strings.Replacer) string {
	if a.option == nil {
		return a.label
	}
	return names.Replace(a.label)
}

func getAnswers(ctx context.Context, tx *sql.Tx, turn uuid.UUID) (map[uuid.UUID]savedAnswer, error) {
	rows, err := tx.QueryContext(ctx, `SELECT a.user_id,a.option_id,a.answer_text,COALESCE(a.answer_text,o.label)
FROM answers a LEFT JOIN question_options o ON o.id=a.option_id WHERE a.turn_id=$1`, turn)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	answers := make(map[uuid.UUID]savedAnswer, 2)
	for rows.Next() {
		var user uuid.UUID
		var a savedAnswer
		if err := rows.Scan(&user, &a.option, &a.text, &a.label); err != nil {
			return nil, err
		}
		answers[user] = a
	}
	return answers, rows.Err()
}

func loadOptions(ctx context.Context, tx *sql.Tx, question uuid.UUID, names *strings.Replacer) ([]Option, error) {
	rows, err := tx.QueryContext(ctx, `SELECT id,label FROM question_options WHERE question_id=$1 ORDER BY position`, question)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	options := make([]Option, 0)
	for rows.Next() {
		var o Option
		if err := rows.Scan(&o.ID, &o.Label); err != nil {
			return nil, err
		}
		o.Label = names.Replace(o.Label)
		options = append(options, o)
	}
	return options, rows.Err()
}

func snapshot(ctx context.Context, tx *sql.Tx, g gameRow, viewer uuid.UUID) (Snapshot, error) {
	result := Snapshot{Summary: g.Summary}
	players, err := getPlayers(ctx, tx, g)
	if err != nil {
		return result, err
	}
	result.Players = players
	err = tx.QueryRowContext(ctx, `SELECT count(*) FILTER (WHERE status='ADVANCED')/2 FROM turns WHERE game_id=$1`, g.GameID).
		Scan(&result.PlayedRounds)
	if err != nil {
		return result, err
	}
	if g.Phase != "" {
		return phaseSnapshot(ctx, tx, g, viewer, result)
	}
	if g.Status != active {
		return result, err
	}
	t, err := getTurn(ctx, tx, g.GameID, g.current)
	if err != nil {
		return result, err
	}
	asPredictor := viewer != t.subject
	names := t.names(players, asPredictor)
	view := t.view(asPredictor, names)
	partner := t.subject
	if viewer == t.subject {
		partner = t.predictor
	}
	view.Options, err = loadOptions(ctx, tx, t.question, names)
	if err != nil {
		return result, err
	}
	answers, err := getAnswers(ctx, tx, t.id)
	if err != nil {
		return result, err
	}
	_, view.OwnAnswered = answers[viewer]
	_, view.PartnerAnswered = answers[partner]
	if t.status == revealed {
		view.Reveal = &Reveal{Answer: answers[t.subject].display(names), Prediction: answers[t.predictor].display(names), Accepted: t.accepted}
		err = tx.QueryRowContext(ctx, `SELECT EXISTS(SELECT 1 FROM turn_acknowledgements WHERE turn_id=$1 AND user_id=$2)`,
			t.id, viewer).Scan(&view.OwnAcknowledged)
		if err != nil {
			return result, err
		}
	}
	result.Turn = &view
	return result, nil
}

func encodeCursor(g Summary) string {
	return base64.RawURLEncoding.EncodeToString([]byte(g.CreatedAt.Format(time.RFC3339Nano) + "|" + g.GameID.String()))
}
