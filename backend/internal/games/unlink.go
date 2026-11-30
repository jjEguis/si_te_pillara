package games

import (
	"context"
	"database/sql"

	"github.com/google/uuid"
)

func EndCouple(ctx context.Context, tx *sql.Tx, coupleID uuid.UUID) error {
	if _, err := tx.ExecContext(ctx, `UPDATE games SET status='CANCELLED',version=version+1
WHERE couple_id=$1 AND status IN ('WAITING','ACTIVE')`, coupleID); err != nil {
		return err
	}
	_, err := tx.ExecContext(ctx, `DELETE FROM answers a USING turns t,games g
WHERE a.turn_id=t.id AND t.game_id=g.id AND g.couple_id=$1 AND g.status='CANCELLED'`, coupleID)
	return err
}
