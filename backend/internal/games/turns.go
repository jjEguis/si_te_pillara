package games

import (
	"context"
	"database/sql"
	"errors"
	"strings"
	"unicode/utf8"

	"github.com/google/uuid"
)

func apply(ctx context.Context, tx *sql.Tx, g *gameRow, viewer uuid.UUID, c Command) (bool, error) {
	switch c.Action {
	case "join":
		if viewer == g.CreatedBy {
			return false, &problem{403, "CREATOR_CANNOT_JOIN", "Tu pareja debe aceptar la invitación."}
		}
		if g.Status == active {
			return false, nil
		}
		if g.Status != waiting {
			return false, closed
		}
		g.Status = active
		if g.Phase != "" {
			_, err := tx.ExecContext(ctx, `UPDATE turns SET status='OPEN' WHERE game_id=$1`, g.GameID)
			return true, err
		}
		return true, openCurrent(ctx, tx, g)
	case "cancel":
		if g.Status == cancelled {
			return false, nil
		}
		if g.Status == completed {
			return false, closed
		}
		g.Status = cancelled
		return true, nil
	case "rematch":
		return rematch(ctx, tx, g, viewer)
	}
	if g.Status != active {
		return false, closed
	}
	if g.Phase != "" {
		return applyPhaseCommand(ctx, tx, g, viewer, c)
	}
	t, err := getTurn(ctx, tx, g.GameID, g.current)
	if err != nil {
		return false, err
	}
	if c.TurnID != t.id {
		return false, closed
	}

	switch c.Action {
	case "answer":
		return submit(ctx, tx, *g, t, viewer, c)
	case "validate":
		return validate(ctx, tx, *g, t, viewer, c.Accepted)
	case "ack":
		return acknowledge(ctx, tx, g, t, viewer)
	default:
		return false, closed
	}
}

func openCurrent(ctx context.Context, tx *sql.Tx, g *gameRow) error {
	if g.current == g.QuestionCount*2 {
		g.Status = completed
		return nil
	}
	_, err := tx.ExecContext(ctx, `UPDATE turns SET status='OPEN' WHERE game_id=$1 AND ordinal=$2`, g.GameID, g.current)
	return err
}

func equal[T comparable](a, b *T) bool {
	if a == nil || b == nil {
		return a == nil && b == nil
	}
	return *a == *b
}

func recordAnswer(ctx context.Context, tx *sql.Tx, t turnRow, viewer uuid.UUID, c Command) (bool, error) {
	var option *uuid.UUID
	var text *string
	switch t.kind {
	case "open":
		if c.AnswerText == nil || c.OptionID != nil {
			return false, invalidAnswer
		}
		value := strings.TrimSpace(*c.AnswerText)
		if value == "" || utf8.RuneCountInString(value) > 120 || strings.ContainsRune(value, 0) {
			return false, invalidAnswer
		}
		text = &value
	case "multiple":
		if c.AnswerText != nil || c.OptionID == nil || *c.OptionID == uuid.Nil {
			return false, invalidAnswer
		}
		var exists bool
		err := tx.QueryRowContext(ctx, `SELECT EXISTS(SELECT 1 FROM question_options WHERE id=$1 AND question_id=$2)`, *c.OptionID, t.question).Scan(&exists)
		if err != nil {
			return false, err
		}
		if !exists {
			return false, invalidAnswer
		}
		option = c.OptionID
	}
	answers, err := getAnswers(ctx, tx, t.id)
	if err != nil {
		return false, err
	}
	if prior, ok := answers[viewer]; ok {
		if equal(prior.option, option) && equal(prior.text, text) {
			return false, nil
		}
		return false, &problem{409, "ANSWER_ALREADY_CONFIRMED", "Ya confirmaste una respuesta para este turno."}
	}
	if t.status != open {
		return false, closed
	}
	_, err = tx.ExecContext(ctx, `INSERT INTO answers(turn_id,user_id,option_id,answer_text) VALUES($1,$2,$3,$4)`, t.id, viewer, option, text)
	return err == nil, err
}

func submit(ctx context.Context, tx *sql.Tx, g gameRow, t turnRow, viewer uuid.UUID, c Command) (bool, error) {
	changed, err := recordAnswer(ctx, tx, t, viewer, c)
	if err != nil || !changed {
		return changed, err
	}
	answers, err := getAnswers(ctx, tx, t.id)
	if err != nil {
		return false, err
	}
	subject, a := answers[t.subject]
	predictor, b := answers[t.predictor]
	if !a || !b {
		return true, nil
	}
	var accepted *bool
	if g.Mode == "competitive" && t.kind == "multiple" {
		match := equal(subject.option, predictor.option)
		accepted = &match
		if match {
			if err = award(ctx, tx, t); err != nil {
				return false, err
			}
		}
	}
	_, err = tx.ExecContext(ctx, `UPDATE turns SET status='REVEALED',accepted=$2 WHERE id=$1`, t.id, accepted)
	return true, err
}

func validate(ctx context.Context, tx *sql.Tx, g gameRow, t turnRow, viewer uuid.UUID, value *bool) (bool, error) {
	if t.status != revealed || t.kind != "open" || g.Mode != "competitive" {
		return false, closed
	}
	if viewer != t.subject {
		return false, &problem{403, "SUBJECT_ONLY", "La persona que respondió valida el acierto."}
	}
	if value == nil {
		return false, invalidAnswer
	}
	if t.accepted != nil {
		if *t.accepted == *value {
			return false, nil
		}
		return false, closed
	}
	if *value {
		if err := award(ctx, tx, t); err != nil {
			return false, err
		}
	}
	_, err := tx.ExecContext(ctx, `UPDATE turns SET accepted=$2 WHERE id=$1`, t.id, *value)
	return true, err
}

func award(ctx context.Context, tx *sql.Tx, t turnRow) error {
	_, err := tx.ExecContext(ctx, `INSERT INTO score_events(turn_id,user_id,delta,reason) VALUES($1,$2,1,'correct')`, t.id, t.predictor)
	return err
}

func acknowledge(ctx context.Context, tx *sql.Tx, g *gameRow, t turnRow, viewer uuid.UUID) (bool, error) {
	if t.status != revealed || (g.Mode == "competitive" && t.accepted == nil) {
		return false, closed
	}
	result, err := tx.ExecContext(ctx, `INSERT INTO turn_acknowledgements(turn_id,user_id) VALUES($1,$2) ON CONFLICT DO NOTHING`, t.id, viewer)
	if err != nil {
		return false, err
	}
	n, err := result.RowsAffected()
	if err != nil || n == 0 {
		return false, err
	}
	var count int
	if err = tx.QueryRowContext(ctx, `SELECT count(*) FROM turn_acknowledgements WHERE turn_id=$1`, t.id).Scan(&count); err != nil {
		return false, err
	}
	if count < 2 {
		return true, nil
	}
	if _, err = tx.ExecContext(ctx, `UPDATE turns SET status='ADVANCED' WHERE id=$1`, t.id); err != nil {
		return false, err
	}
	g.current++
	return true, openCurrent(ctx, tx, g)
}

// rematch lands the player on the shared rematch game: the first player to ask
// creates a WAITING game, and the partner's request activates it right away so
// nobody stays stuck on the invitation screen.
func rematch(ctx context.Context, tx *sql.Tx, g *gameRow, viewer uuid.UUID) (bool, error) {
	if g.Status != completed {
		return false, notFinished
	}
	if _, err := tx.ExecContext(ctx, `SELECT pg_advisory_xact_lock(hashtextextended($1,0))`, "rematch:"+g.coupleID.String()); err != nil {
		return false, err
	}
	var id uuid.UUID
	err := tx.QueryRowContext(ctx, `SELECT id FROM games WHERE couple_id=$1 AND status='WAITING'
AND id<>$2 AND created_at>=$3 ORDER BY created_at DESC LIMIT 1 FOR UPDATE`,
		g.coupleID, g.GameID, *g.CompletedAt).Scan(&id)
	if errors.Is(err, sql.ErrNoRows) {
		id, err = startGame(ctx, tx, g.coupleID, viewer, CreateInput{
			CategoryID: g.CategoryID, QuestionType: g.QuestionType, QuestionCount: newGameRounds,
			Mode: "competitive", CategorySelection: "manual",
		})
	}
	if err != nil {
		return false, err
	}
	next, err := scanGame(tx.QueryRowContext(ctx, selectGame+" WHERE g.id=$1 FOR UPDATE", id))
	if err != nil {
		return false, err
	}
	if next.CreatedBy != viewer {
		if next.Phase != "" {
			if _, err = tx.ExecContext(ctx, `UPDATE turns SET status='OPEN' WHERE game_id=$1`, id); err != nil {
				return false, err
			}
		} else if err = openCurrent(ctx, tx, &next); err != nil {
			return false, err
		}
		next.Status = active
	}
	if err = tx.QueryRowContext(ctx, `UPDATE games SET status=$2,version=version+1 WHERE id=$1 RETURNING version`,
		next.GameID, next.Status).Scan(&next.Version); err != nil {
		return false, err
	}
	*g = next
	return true, nil
}
