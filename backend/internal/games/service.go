package games

import (
	"bytes"
	"context"
	"crypto/sha256"
	"database/sql"
	"encoding/json"
	"errors"
	"regexp"

	"github.com/google/uuid"
)

type Service struct {
	DB      *sql.DB
	Publish func(Event, []uuid.UUID)
}

var validKey = regexp.MustCompile(`^[A-Za-z0-9_-]{8,128}$`)

type replay struct {
	key    string
	digest [32]byte
}

func makeReplay(key string, input any) (replay, error) {
	if key == "" {
		return replay{}, nil
	}
	if !validKey.MatchString(key) {
		return replay{}, &problem{400, "INVALID_IDEMPOTENCY_KEY", "Usa una clave de reintento válida."}
	}
	data, err := json.Marshal(input)
	if err != nil {
		return replay{}, err
	}
	return replay{key: key, digest: sha256.Sum256(data)}, nil
}

func (r replay) existing(ctx context.Context, tx *sql.Tx, user uuid.UUID) (*uuid.UUID, error) {
	if r.key == "" {
		return nil, nil
	}
	if _, err := tx.ExecContext(ctx, `SELECT pg_advisory_xact_lock(hashtextextended($1,0))`, user.String()+":"+r.key); err != nil {
		return nil, err
	}
	var hash []byte
	var id uuid.UUID
	err := tx.QueryRowContext(ctx, `SELECT request_hash,game_id FROM game_commands
WHERE user_id=$1 AND key=$2 AND expires_at>statement_timestamp()`, user, r.key).Scan(&hash, &id)
	if errors.Is(err, sql.ErrNoRows) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	if !bytes.Equal(hash, r.digest[:]) {
		return nil, keyConflict
	}
	return &id, nil
}

func (r replay) save(ctx context.Context, tx *sql.Tx, user, game uuid.UUID) error {
	if r.key == "" {
		return nil
	}
	_, err := tx.ExecContext(ctx, `INSERT INTO game_commands(user_id,key,request_hash,game_id)
VALUES($1,$2,$3,$4) ON CONFLICT(user_id,key) DO UPDATE SET request_hash=excluded.request_hash,
game_id=excluded.game_id,expires_at=excluded.expires_at`, user, r.key, r.digest[:], game)
	return err
}

func (s Service) Create(ctx context.Context, viewer uuid.UUID, in CreateInput, key string) (Snapshot, error) {
	if in.Mode == "" {
		in.Mode = "competitive"
	}
	if in.QuestionType == "" {
		in.QuestionType = "multiple"
	}
	roulette := in.CategorySelection == "roulette"
	if (in.CategoryID == uuid.Nil) != roulette || (in.CategorySelection != "" && in.CategorySelection != "manual" && !roulette) ||
		(in.QuestionCount != 0 && in.QuestionCount != 5 && in.QuestionCount != 10 && in.QuestionCount != 15) ||
		(in.Mode != "competitive" && in.Mode != "casual") ||
		(in.QuestionType != "mixed" && in.QuestionType != "open" && in.QuestionType != "multiple") {
		return Snapshot{}, &problem{400, "INVALID_GAME", "Revisa la categoría, el modo y la cantidad de preguntas."}
	}
	retry, err := makeReplay(key, in)
	if err != nil {
		return Snapshot{}, err
	}
	tx, err := s.DB.BeginTx(ctx, nil)
	if err != nil {
		return Snapshot{}, err
	}
	defer tx.Rollback()
	prev, err := retry.existing(ctx, tx, viewer)
	if err != nil {
		return Snapshot{}, err
	}
	couple, err := lockCouple(ctx, tx, viewer, prev)
	if err != nil {
		return Snapshot{}, err
	}
	if prev != nil {
		g, err := findGame(ctx, tx, *prev, couple, viewer, false)
		if err != nil {
			return Snapshot{}, err
		}
		return finish(ctx, tx, g, viewer)
	}
	in.QuestionCount = newGameRounds
	in.Mode = "competitive"
	if roulette {
		in.CategoryID, err = rouletteCategory(ctx, tx, couple, in.QuestionType)
		if err != nil {
			return Snapshot{}, err
		}
	} else {
		in.CategorySelection = "manual"
	}
	id, err := startGame(ctx, tx, couple, viewer, in)
	if err != nil {
		return Snapshot{}, err
	}
	g, err := findGame(ctx, tx, id, couple, viewer, false)
	if err != nil {
		return Snapshot{}, err
	}
	if err = retry.save(ctx, tx, viewer, id); err != nil {
		return Snapshot{}, err
	}
	result, err := finish(ctx, tx, g, viewer)
	if err == nil {
		s.notify("game.invited", g, result.Players)
	}
	return result, err
}

func startGame(ctx context.Context, tx *sql.Tx, couple, viewer uuid.UUID, in CreateInput) (uuid.UUID, error) {
	questions, err := pickQuestions(ctx, tx, in)
	if err != nil {
		return uuid.Nil, err
	}
	var partner uuid.UUID
	err = tx.QueryRowContext(ctx, `SELECT user_id FROM couple_members WHERE couple_id=$1 AND active AND user_id<>$2`, couple, viewer).Scan(&partner)
	if err != nil {
		return uuid.Nil, err
	}
	var id uuid.UUID
	err = tx.QueryRowContext(ctx, `INSERT INTO games(couple_id,category_id,created_by,mode,question_type,question_count,phase,category_selection)
VALUES($1,$2,$3,$4,$5,$6,$7,$8) RETURNING id`, couple, in.CategoryID, viewer, in.Mode, in.QuestionType, in.QuestionCount, answerPhase, in.CategorySelection).Scan(&id)
	if err != nil {
		return uuid.Nil, err
	}
	if _, err = tx.ExecContext(ctx, `INSERT INTO game_players(game_id,user_id) VALUES($1,$2),($1,$3)`, id, viewer, partner); err != nil {
		return uuid.Nil, err
	}
	for i, q := range questions {
		if _, err = tx.ExecContext(ctx, `INSERT INTO turns(game_id,question_id,ordinal,subject_id,predictor_id)
VALUES($1,$2,$3,$4,$5),($1,$2,$3+1,$5,$4)`, id, q, i*2, viewer, partner); err != nil {
			return uuid.Nil, err
		}
	}
	return id, nil
}

func rouletteCategory(ctx context.Context, tx *sql.Tx, couple uuid.UUID, kind string) (uuid.UUID, error) {
	// Keep two concurrent spins for the same couple from choosing the same unused category.
	if _, err := tx.ExecContext(ctx, `SELECT pg_advisory_xact_lock(hashtextextended($1,0))`, "roulette:"+couple.String()); err != nil {
		return uuid.Nil, err
	}
	var category uuid.UUID
	err := tx.QueryRowContext(ctx, `SELECT c.id FROM categories c
JOIN questions q ON q.category_id=c.id AND q.active AND ($2='mixed' OR q.type=$2)
WHERE c.active
GROUP BY c.id HAVING count(*)>=$3 AND ($2<>'mixed' OR count(DISTINCT q.type)>1)
ORDER BY (SELECT max(g.created_at) FROM games g
    WHERE g.couple_id=$1 AND g.category_id=c.id AND g.category_selection='roulette' AND g.status<>'CANCELLED') NULLS FIRST,
    random()
LIMIT 1`, couple, kind, newGameRounds).Scan(&category)
	if errors.Is(err, sql.ErrNoRows) {
		return category, &problem{409, "INSUFFICIENT_QUESTIONS", "No hay categorías con suficientes preguntas para esta configuración."}
	}
	return category, err
}

func pickQuestions(ctx context.Context, tx *sql.Tx, in CreateInput) ([]uuid.UUID, error) {
	rows, err := tx.QueryContext(ctx, `SELECT q.id,q.type FROM questions q JOIN categories c ON c.id=q.category_id
WHERE c.id=$1 AND c.active AND q.active AND ($2='mixed' OR q.type=$2) ORDER BY random()`, in.CategoryID, in.QuestionType)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var choice, written []uuid.UUID
	for rows.Next() {
		var id uuid.UUID
		var kind string
		if err := rows.Scan(&id, &kind); err != nil {
			return nil, err
		}
		if kind == "open" {
			written = append(written, id)
		} else {
			choice = append(choice, id)
		}
	}
	if err := rows.Err(); err != nil {
		return nil, err
	}
	if len(choice)+len(written) < in.QuestionCount ||
		(in.QuestionType == "mixed" && (len(choice) == 0 || len(written) == 0)) {
		return nil, &problem{409, "INSUFFICIENT_QUESTIONS", "No hay suficientes preguntas para esta configuración."}
	}
	result := make([]uuid.UUID, 0, in.QuestionCount)
	for i := 0; len(result) < in.QuestionCount; i++ {
		if i < len(choice) {
			result = append(result, choice[i])
		}
		if len(result) < in.QuestionCount && i < len(written) {
			result = append(result, written[i])
		}
	}
	return result, nil
}

func (s Service) Get(ctx context.Context, viewer, id uuid.UUID) (Snapshot, error) {
	tx, err := s.DB.BeginTx(ctx, nil)
	if err != nil {
		return Snapshot{}, err
	}
	defer tx.Rollback()
	couple, err := lockCouple(ctx, tx, viewer, &id)
	if err != nil {
		return Snapshot{}, err
	}
	g, err := findGame(ctx, tx, id, couple, viewer, false)
	if err != nil {
		return Snapshot{}, err
	}
	return finish(ctx, tx, g, viewer)
}

func (s Service) Change(ctx context.Context, viewer, id uuid.UUID, command Command, key string) (Snapshot, error) {
	retry, err := makeReplay(key, struct {
		Game    uuid.UUID
		Command Command
	}{id, command})
	if err != nil {
		return Snapshot{}, err
	}
	tx, err := s.DB.BeginTx(ctx, nil)
	if err != nil {
		return Snapshot{}, err
	}
	defer tx.Rollback()
	prev, err := retry.existing(ctx, tx, viewer)
	if err != nil {
		return Snapshot{}, err
	}
	couple, err := lockCouple(ctx, tx, viewer, &id)
	if err != nil {
		return Snapshot{}, err
	}
	g, err := findGame(ctx, tx, id, couple, viewer, true)
	if err != nil {
		return Snapshot{}, err
	}
	if prev != nil {
		return finish(ctx, tx, g, viewer)
	}
	changed, err := apply(ctx, tx, &g, viewer, command)
	if err != nil {
		return Snapshot{}, err
	}
	if changed && command.Action != "rematch" {
		err = tx.QueryRowContext(ctx, `UPDATE games SET status=$2,current_turn=$3,version=version+1,phase=NULLIF($4,''),
completed_at=CASE WHEN $2='COMPLETED' THEN statement_timestamp() ELSE NULL END
WHERE id=$1 RETURNING version,completed_at`, id, g.Status, g.current, g.Phase).Scan(&g.Version, &g.CompletedAt)
		if err != nil {
			return Snapshot{}, err
		}
		if g.CompletedAt != nil {
			utc := g.CompletedAt.UTC()
			g.CompletedAt = &utc
		}
		if g.Status == cancelled || (g.Status == completed && g.Phase == "") {
			if _, err = tx.ExecContext(ctx, `DELETE FROM answers a USING turns t WHERE a.turn_id=t.id AND t.game_id=$1`, id); err != nil {
				return Snapshot{}, err
			}
		}
	}
	if err = retry.save(ctx, tx, viewer, g.GameID); err != nil {
		return Snapshot{}, err
	}
	result, err := finish(ctx, tx, g, viewer)
	if err == nil && changed {
		s.notify("game.updated", g, result.Players)
	}
	return result, err
}

func finish(ctx context.Context, tx *sql.Tx, g gameRow, viewer uuid.UUID) (Snapshot, error) {
	view, err := snapshot(ctx, tx, g, viewer)
	if err == nil {
		err = tx.Commit()
	}
	return view, err
}

func (s Service) notify(kind string, g gameRow, players []Player) {
	if s.Publish == nil {
		return
	}
	ids := make([]uuid.UUID, 0, len(players))
	for _, p := range players {
		ids = append(ids, p.UserID)
	}
	s.Publish(Event{Type: kind, GameID: g.GameID, Version: g.Version, CoupleID: g.coupleID}, ids)
}
