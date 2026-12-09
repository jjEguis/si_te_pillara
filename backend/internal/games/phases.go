package games

import (
	"context"
	"database/sql"
	"errors"

	"github.com/google/uuid"
)

// Each phase uses a single turn per player and question. The predicate is shared
// by progress counters and command authorization so the visible turn is actionable.
func phaseRules(phase string) (role, included, submitted string) {
	switch phase {
	case answerPhase:
		return "t.subject_id", "true", `t.status='SKIPPED' OR EXISTS (
SELECT 1 FROM answers a WHERE a.turn_id=t.id AND a.user_id=t.subject_id)`
	case predictPhase:
		return "t.predictor_id", "true", `t.status='SKIPPED' OR EXISTS (
SELECT 1 FROM answers a WHERE a.turn_id=t.id AND a.user_id=t.predictor_id)`
	default:
		return "t.subject_id", "q.type='open' AND t.status<>'SKIPPED'", "t.accepted IS NOT NULL"
	}
}

func phaseProgress(ctx context.Context, tx *sql.Tx, g gameRow, viewer uuid.UUID) (*PhaseProgress, error) {
	if g.Phase == "" {
		return nil, nil
	}
	p := PhaseProgress{PhaseTotal: g.QuestionCount}
	if g.Status != active {
		if g.Status == completed {
			p.OwnProgress, p.PartnerProgress = p.PhaseTotal, p.PhaseTotal
		}
		return &p, nil
	}
	role, included, submitted := phaseRules(g.Phase)
	err := tx.QueryRowContext(ctx, `SELECT count(*) FILTER(WHERE `+role+`=$2 AND (`+submitted+`)),
count(*) FILTER(WHERE `+role+`<>$2 AND (`+submitted+`)), count(*)/2
FROM turns t JOIN questions q ON q.id=t.question_id WHERE t.game_id=$1 AND (`+included+`)`,
		g.GameID, viewer).Scan(&p.OwnProgress, &p.PartnerProgress, &p.PhaseTotal)
	return &p, err
}

func phaseTurn(ctx context.Context, tx *sql.Tx, g gameRow, viewer uuid.UUID) (turnRow, error) {
	role, included, submitted := phaseRules(g.Phase)
	return scanTurn(tx.QueryRowContext(ctx, selectTurn+` WHERE t.game_id=$1 AND `+role+`=$2
AND (`+included+`) AND NOT (`+submitted+`) ORDER BY t.ordinal LIMIT 1`, g.GameID, viewer))
}

func applyPhaseCommand(ctx context.Context, tx *sql.Tx, g *gameRow, viewer uuid.UUID, c Command) (bool, error) {
	allowed := (c.Action == "answer" && (g.Phase == answerPhase || g.Phase == predictPhase)) ||
		(c.Action == "skip" && g.Phase == answerPhase) || (c.Action == "validate" && g.Phase == reviewPhase)
	if !allowed {
		return false, closed
	}
	t, err := phaseTurn(ctx, tx, *g, viewer)
	if errors.Is(err, sql.ErrNoRows) || (err == nil && t.id != c.TurnID) {
		return false, closed
	}
	if err != nil {
		return false, err
	}
	var changed bool
	switch c.Action {
	case "answer":
		changed, err = recordAnswer(ctx, tx, t, viewer, c)
	case "validate":
		changed, err = validate(ctx, tx, *g, t, viewer, c.Accepted)
	case "skip":
		base := t.ordinal / 2 * 2
		if _, err = tx.ExecContext(ctx, `DELETE FROM answers a USING turns t
WHERE a.turn_id=t.id AND t.game_id=$1 AND t.ordinal IN ($2,$2+1)`, g.GameID, base); err != nil {
			return false, err
		}
		_, err = tx.ExecContext(ctx, `UPDATE turns SET status='SKIPPED' WHERE game_id=$1 AND ordinal IN ($2,$2+1)`, g.GameID, base)
		changed = err == nil
	}
	if err != nil || !changed {
		return changed, err
	}
	return true, advancePhase(ctx, tx, g, viewer)
}

func advancePhase(ctx context.Context, tx *sql.Tx, g *gameRow, viewer uuid.UUID) error {
	for {
		progress, err := phaseProgress(ctx, tx, *g, viewer)
		if err != nil {
			return err
		}
		if progress.OwnProgress < progress.PhaseTotal || progress.PartnerProgress < progress.PhaseTotal {
			g.PhaseProgress = progress
			return nil
		}
		switch g.Phase {
		case answerPhase:
			g.Phase = predictPhase
		case predictPhase:
			if _, err := tx.ExecContext(ctx, `UPDATE turns t SET status='REVEALED',accepted=(a.option_id=b.option_id)
FROM answers a,answers b WHERE t.game_id=$1 AND t.status<>'SKIPPED'
AND a.turn_id=t.id AND a.user_id=t.subject_id AND b.turn_id=t.id AND b.user_id=t.predictor_id`, g.GameID); err != nil {
				return err
			}
			if _, err := tx.ExecContext(ctx, `INSERT INTO score_events(turn_id,user_id,delta,reason)
SELECT id,predictor_id,1,'correct' FROM turns WHERE game_id=$1 AND accepted IS TRUE`, g.GameID); err != nil {
				return err
			}
			g.Phase = reviewPhase
		case reviewPhase:
			if _, err := tx.ExecContext(ctx, `UPDATE turns SET status='ADVANCED' WHERE game_id=$1 AND status='REVEALED'`, g.GameID); err != nil {
				return err
			}
			g.Phase, g.Status = resultsPhase, completed
			return nil
		}
	}
}

func phaseSnapshot(ctx context.Context, tx *sql.Tx, g gameRow, viewer uuid.UUID, result Snapshot) (Snapshot, error) {
	var err error
	if result.PhaseProgress == nil {
		result.PhaseProgress, err = phaseProgress(ctx, tx, g, viewer)
		if err != nil {
			return result, err
		}
	}
	if g.Status == completed {
		if result.PlayedRounds > 0 && len(result.Players) == 2 {
			a, b := result.Players[0], result.Players[1]
			switch {
			case a.Score > b.Score:
				result.WinnerID = &a.UserID
			case b.Score > a.Score:
				result.WinnerID = &b.UserID
			default:
				result.Tied = true
			}
		}
		result.Details, err = resultDetails(ctx, tx, g.GameID, result.Players)
		return result, err
	}
	if g.Status != active || result.OwnProgress == result.PhaseTotal {
		return result, nil
	}
	t, err := phaseTurn(ctx, tx, g, viewer)
	if errors.Is(err, sql.ErrNoRows) {
		return result, nil
	}
	if err != nil {
		return result, err
	}
	names := t.names(result.Players)
	view := t.view(g.Phase == predictPhase, names)
	view.Options, err = loadOptions(ctx, tx, t.question, names)
	if err != nil {
		return result, err
	}
	if g.Phase == reviewPhase {
		answers, err := getAnswers(ctx, tx, t.id)
		if err != nil {
			return result, err
		}
		view.OwnAnswered, view.PartnerAnswered = true, true
		view.Reveal = &Reveal{Answer: answers[t.subject].display(names), Prediction: answers[t.predictor].display(names)}
	}
	result.Turn = &view
	return result, nil
}

func resultDetails(ctx context.Context, tx *sql.Tx, game uuid.UUID, players []Player) ([]ResultDetail, error) {
	rows, err := tx.QueryContext(ctx, `SELECT t.ordinal,q.prompt,t.subject_id,t.predictor_id,
COALESCE(a.answer_text,ao.label),COALESCE(b.answer_text,bo.label),t.accepted,
a.option_id IS NOT NULL,b.option_id IS NOT NULL
FROM turns t JOIN games g ON g.id=t.game_id JOIN questions q ON q.id=t.question_id
JOIN answers a ON a.turn_id=t.id AND a.user_id=t.subject_id
JOIN answers b ON b.turn_id=t.id AND b.user_id=t.predictor_id
LEFT JOIN question_options ao ON ao.id=a.option_id LEFT JOIN question_options bo ON bo.id=b.option_id
WHERE t.game_id=$1 AND g.completed_at>statement_timestamp()-interval '24 hours' ORDER BY t.ordinal`, game)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var details []ResultDetail
	for rows.Next() {
		var detail ResultDetail
		var answerOption, predictionOption bool
		if err := rows.Scan(&detail.Ordinal, &detail.Prompt, &detail.SubjectID, &detail.PredictorID,
			&detail.Answer, &detail.Prediction, &detail.Accepted, &answerOption, &predictionOption); err != nil {
			return nil, err
		}
		names := (turnRow{subject: detail.SubjectID, predictor: detail.PredictorID}).names(players)
		detail.Prompt = names.Replace(detail.Prompt)
		if answerOption {
			detail.Answer = names.Replace(detail.Answer)
		}
		if predictionOption {
			detail.Prediction = names.Replace(detail.Prediction)
		}
		details = append(details, detail)
	}
	return details, rows.Err()
}

func PurgeExpiredResults(ctx context.Context, db *sql.DB) error {
	_, err := db.ExecContext(ctx, `DELETE FROM answers a USING turns t,games g
WHERE a.turn_id=t.id AND t.game_id=g.id AND g.phase='RESULTS'
AND g.completed_at<=statement_timestamp()-interval '24 hours'`)
	return err
}
