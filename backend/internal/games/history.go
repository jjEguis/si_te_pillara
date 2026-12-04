package games

import (
	"context"
	"database/sql"
	"encoding/base64"
	"strings"
	"time"

	"github.com/google/uuid"
)

type Page struct {
	Games      []Summary `json:"games"`
	NextCursor string    `json:"nextCursor,omitempty"`
}

func (s Service) List(ctx context.Context, viewer uuid.UUID, status, cursor string, limit int) (Page, error) {
	if status == "" {
		status = "LIVE"
	}
	status = strings.ToUpper(status)
	switch status {
	case "LIVE", active, waiting, completed, cancelled:
	default:
		return Page{}, &problem{400, "INVALID_STATUS", "El estado solicitado no es válido."}
	}
	var cutoff *time.Time
	var id *uuid.UUID
	if cursor != "" {
		raw, err := base64.RawURLEncoding.DecodeString(cursor)
		stamp, key, ok := strings.Cut(string(raw), "|")
		when, terr := time.Parse(time.RFC3339Nano, stamp)
		game, gerr := uuid.Parse(key)
		if err != nil || !ok || terr != nil || gerr != nil {
			return Page{}, &problem{400, "INVALID_CURSOR", "El cursor no es válido."}
		}
		cutoff, id = &when, &game
	}
	if limit < 1 || limit > 50 {
		return Page{}, &problem{400, "INVALID_LIMIT", "El límite debe estar entre 1 y 50."}
	}
	tx, err := s.DB.BeginTx(ctx, &sql.TxOptions{Isolation: sql.LevelRepeatableRead})
	if err != nil {
		return Page{}, err
	}
	defer tx.Rollback()
	couple, err := lockCouple(ctx, tx, viewer, nil)
	if err != nil {
		return Page{}, err
	}
	rows, err := tx.QueryContext(ctx, selectGame+` WHERE g.couple_id=$1 AND EXISTS(
SELECT 1 FROM game_players WHERE game_id=g.id AND user_id=$2)
AND (g.status=$3 OR ($3='LIVE' AND g.status IN ('ACTIVE','WAITING')))
AND ($4::timestamptz IS NULL OR (g.created_at,g.id)<($4,$5::uuid))
ORDER BY g.created_at DESC,g.id DESC LIMIT $6`, couple, viewer, status, cutoff, id, limit+1)
	if err != nil {
		return Page{}, err
	}
	defer rows.Close()
	page := Page{Games: make([]Summary, 0, limit)}
	for rows.Next() {
		g, err := scanGame(rows)
		if err != nil {
			return Page{}, err
		}
		if len(page.Games) == limit {
			page.NextCursor = encodeCursor(page.Games[limit-1])
			break
		}
		page.Games = append(page.Games, g.Summary)
	}
	if err = rows.Err(); err != nil {
		return Page{}, err
	}
	rows.Close()
	for i := range page.Games {
		game := &page.Games[i]
		game.PhaseProgress, err = phaseProgress(ctx, tx, gameRow{Summary: *game}, viewer)
		if err != nil {
			return Page{}, err
		}
	}
	return page, tx.Commit()
}

func (s Service) Statistics(ctx context.Context, viewer uuid.UUID) (Stats, error) {
	tx, err := s.DB.BeginTx(ctx, nil)
	if err != nil {
		return Stats{}, err
	}
	defer tx.Rollback()
	couple, err := lockCouple(ctx, tx, viewer, nil)
	if err != nil {
		return Stats{}, err
	}
	var stats Stats
	err = tx.QueryRowContext(ctx, `WITH finished AS (
SELECT g.id,g.mode FROM games g WHERE g.couple_id=$1 AND g.status='COMPLETED'
AND EXISTS(SELECT 1 FROM game_players WHERE game_id=g.id AND user_id=$2)
), results AS (
SELECT f.id,f.mode,count(DISTINCT t.id) FILTER(WHERE t.status='ADVANCED')/2 AS rounds,
COALESCE(sum(delta) FILTER(WHERE user_id=$2),0) AS own,
COALESCE(sum(delta) FILTER(WHERE user_id<>$2),0) AS partner
FROM finished f JOIN turns t ON t.game_id=f.id LEFT JOIN score_events e ON e.turn_id=t.id
GROUP BY f.id,f.mode
)
SELECT count(*),count(*) FILTER(WHERE mode='competitive'),
count(*) FILTER(WHERE mode='competitive' AND rounds>0 AND own>partner),
count(*) FILTER(WHERE mode='competitive' AND rounds>0 AND own<partner),
count(*) FILTER(WHERE mode='competitive' AND rounds>0 AND own=partner),
COALESCE(sum(own+partner) FILTER(WHERE mode='competitive'),0),
COALESCE(sum(rounds*2) FILTER(WHERE mode='competitive'),0) FROM results`, couple, viewer).Scan(
		&stats.Matches, &stats.Competitive, &stats.OwnWins, &stats.PartnerWins, &stats.Ties, &stats.Correct, &stats.Opportunities)
	if err != nil {
		return stats, err
	}
	return stats, tx.Commit()
}
