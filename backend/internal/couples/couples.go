package couples

import (
	"bytes"
	"context"
	"database/sql"
	"errors"
	"net/http"
	"time"

	"github.com/google/uuid"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/database/dbgen"
	"github.com/jjEguis/si_te_pillara/backend/internal/platform/httpapi"
	"github.com/jjEguis/si_te_pillara/backend/internal/users"
)

type Handler struct {
	OnChange      func([]uuid.UUID)
	EndGames      func(context.Context, *sql.Tx, uuid.UUID) error
	DB            *sql.DB
	Queries       *dbgen.Queries
	InviteCodeKey []byte
}

type link struct {
	ID               uuid.UUID `json:"id"`
	PartnerID        uuid.UUID `json:"partnerId"`
	PartnerName      string    `json:"partnerName"`
	PartnerHasAvatar bool      `json:"partnerHasAvatar,omitempty"`
	CreatedAt        time.Time `json:"createdAt"`
}

func notLinked(w http.ResponseWriter, r *http.Request) {
	httpapi.Error(w, r, http.StatusNotFound, "NO_ACTIVE_COUPLE", "Todavía no tienes una pareja vinculada.")
}

func invalidInvitation(w http.ResponseWriter, r *http.Request) {
	httpapi.Error(w, r, http.StatusNotFound, "INVITATION_NOT_AVAILABLE", "El código no existe, venció o ya se usó.")
}

func checkUnlinked(w http.ResponseWriter, r *http.Request, q *dbgen.Queries, id uuid.UUID) bool {
	linked, err := q.HasActiveMembership(r.Context(), id)
	if err != nil {
		httpapi.Internal(w, r, err)
		return false
	}
	if linked {
		httpapi.Error(w, r, http.StatusConflict, "ALREADY_LINKED", "Alguna de las dos personas ya tiene una pareja vinculada.")
		return false
	}
	return true
}

func (h Handler) Invite(w http.ResponseWriter, r *http.Request) {
	if len(h.InviteCodeKey) < minInviteKeyLength {
		httpapi.Error(w, r, http.StatusServiceUnavailable, "INVITATIONS_UNAVAILABLE", "Por ahora no se pueden generar invitaciones.")
		return
	}
	ctx := r.Context()
	member := httpapi.User(r).UserID
	tx, err := h.DB.BeginTx(ctx, nil)
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	defer tx.Rollback()
	q := h.Queries.WithTx(tx)
	if err := users.Lock(ctx, q, member); err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	if !checkUnlinked(w, r, q, member) {
		return
	}
	if err := q.ClosePendingCouples(ctx, member); err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	id, err := q.NewCouple(ctx)
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	for range 8 {
		code := newInvitationCode()
		hash := invitationHash(code, h.InviteCodeKey)
		expires, err := q.NewInvitation(ctx, dbgen.NewInvitationParams{CoupleID: id, CreatedBy: member, CodeHash: hash})
		if errors.Is(err, sql.ErrNoRows) {
			continue
		}
		if err == nil {
			err = tx.Commit()
		}
		if err != nil {
			httpapi.Internal(w, r, err)
			return
		}
		httpapi.JSON(w, http.StatusCreated, struct {
			Code      string    `json:"code"`
			ExpiresAt time.Time `json:"expiresAt"`
		}{Code: code, ExpiresAt: expires.UTC()})
		return
	}
	httpapi.Error(w, r, http.StatusServiceUnavailable, "INVITATIONS_UNAVAILABLE", "No pudimos generar un código. Inténtalo de nuevo.")
}

func (h Handler) Join(w http.ResponseWriter, r *http.Request) {
	var input struct {
		Code string `json:"code"`
	}
	if !httpapi.ReadJSON(w, r, &input) {
		return
	}
	hash := invitationHash(input.Code, h.InviteCodeKey)
	if hash == nil {
		invalidInvitation(w, r)
		return
	}
	ctx := r.Context()
	member := httpapi.User(r).UserID
	creator, err := h.Queries.InvitationCreator(ctx, hash)
	if errors.Is(err, sql.ErrNoRows) {
		invalidInvitation(w, r)
		return
	}
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	if creator == member {
		httpapi.Error(w, r, http.StatusForbidden, "OWN_INVITATION", "Comparte tu código con la otra persona.")
		return
	}
	tx, err := h.DB.BeginTx(ctx, nil)
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	defer tx.Rollback()
	q := h.Queries.WithTx(tx)
	// Every redemption takes user locks in the same order, including crossed invitations.
	first, second := creator, member
	if bytes.Compare(first[:], second[:]) > 0 {
		first, second = second, first
	}
	for _, id := range []uuid.UUID{first, second} {
		if err := users.Lock(ctx, q, id); err != nil {
			httpapi.Internal(w, r, err)
			return
		}
	}
	coupleID, err := q.ConsumeInvitation(ctx, hash)
	if errors.Is(err, sql.ErrNoRows) {
		invalidInvitation(w, r)
		return
	}
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	if !checkUnlinked(w, r, q, creator) || !checkUnlinked(w, r, q, member) {
		return
	}
	couple, err := q.ActivateCouple(ctx, coupleID)
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	for _, id := range []uuid.UUID{creator, member} {
		if err := q.AddMember(ctx, dbgen.AddMemberParams{CoupleID: couple.ID, UserID: id}); err != nil {
			httpapi.Internal(w, r, err)
			return
		}
	}
	if err := q.ClosePendingCouples(ctx, member); err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	partner, err := q.FindActiveCouple(ctx, member)
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	if err := tx.Commit(); err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	if h.OnChange != nil {
		h.OnChange([]uuid.UUID{creator, member})
	}
	httpapi.JSON(w, http.StatusOK, coupleLink(partner))
}

func (h Handler) Get(w http.ResponseWriter, r *http.Request) {
	couple, err := h.Queries.FindActiveCouple(r.Context(), httpapi.User(r).UserID)
	if errors.Is(err, sql.ErrNoRows) {
		notLinked(w, r)
		return
	}
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	httpapi.JSON(w, http.StatusOK, coupleLink(couple))
}

func (h Handler) Delete(w http.ResponseWriter, r *http.Request) {
	ctx := r.Context()
	userID := httpapi.User(r).UserID
	tx, err := h.DB.BeginTx(ctx, nil)
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	defer tx.Rollback()
	q := h.Queries.WithTx(tx)
	if err := users.Lock(ctx, q, userID); err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	peer, err := q.FindActiveCouple(ctx, userID)
	if errors.Is(err, sql.ErrNoRows) {
		notLinked(w, r)
		return
	}
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	id, err := q.EndCouple(ctx, userID)
	if errors.Is(err, sql.ErrNoRows) {
		notLinked(w, r)
		return
	}
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	err = q.DeactivateMembers(ctx, id)
	if err == nil && h.EndGames != nil {
		err = h.EndGames(ctx, tx, id)
	}
	if err == nil {
		err = tx.Commit()
	}
	if err != nil {
		httpapi.Internal(w, r, err)
		return
	}
	if h.OnChange != nil {
		h.OnChange([]uuid.UUID{userID, peer.PartnerID})
	}
	w.WriteHeader(http.StatusNoContent)
}

func coupleLink(row dbgen.FindActiveCoupleRow) link {
	return link{
		ID: row.ID, PartnerID: row.PartnerID, CreatedAt: row.CreatedAt.UTC(),
		PartnerName: row.PartnerName, PartnerHasAvatar: row.PartnerHasAvatar,
	}
}
