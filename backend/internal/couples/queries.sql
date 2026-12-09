-- name: FindActiveCouple :one
SELECT c.id, c.created_at, other.user_id AS partner_id, u.display_name AS partner_name,
       EXISTS (SELECT 1 FROM user_avatars WHERE user_id = u.id)::boolean AS partner_has_avatar
FROM couple_members mine
JOIN couples c ON c.id = mine.couple_id AND c.status = 'active'
JOIN couple_members other ON other.couple_id = c.id AND other.user_id <> mine.user_id AND other.active
JOIN users u ON u.id = other.user_id
WHERE mine.user_id = $1 AND mine.active;

-- name: HasActiveMembership :one
SELECT EXISTS (SELECT 1 FROM couple_members WHERE user_id = $1 AND active)::boolean AS linked;

-- name: ClosePendingCouples :exec
UPDATE couples c SET status = 'ended', ended_at = statement_timestamp()
FROM invitations i WHERE i.couple_id = c.id AND i.created_by = $1 AND c.status = 'pending';

-- name: NewCouple :one
INSERT INTO couples (status) VALUES ('pending') RETURNING id;

-- name: NewInvitation :one
INSERT INTO invitations (couple_id, created_by, code_hash, expires_at)
VALUES ($1, $2, $3, statement_timestamp() + interval '15 minutes')
ON CONFLICT (code_hash) DO NOTHING
RETURNING expires_at;

-- name: InvitationCreator :one
SELECT created_by FROM invitations i JOIN couples c ON c.id = i.couple_id AND c.status = 'pending' WHERE code_hash = $1
  AND used_at IS NULL AND expires_at > statement_timestamp();

-- name: ConsumeInvitation :one
UPDATE invitations
SET used_at = statement_timestamp()
WHERE code_hash = $1 AND used_at IS NULL AND expires_at > statement_timestamp()
  AND EXISTS (SELECT 1 FROM couples c WHERE c.id = invitations.couple_id AND c.status = 'pending')
RETURNING couple_id;

-- name: ActivateCouple :one
UPDATE couples SET status = 'active', created_at = statement_timestamp()
WHERE id = $1 AND status = 'pending'
RETURNING id, created_at;

-- name: AddMember :exec
INSERT INTO couple_members (couple_id, user_id) VALUES ($1, $2);

-- name: EndCouple :one
UPDATE couples c SET status = 'ended', ended_at = statement_timestamp()
FROM couple_members m
WHERE m.couple_id = c.id AND m.user_id = $1 AND m.active AND c.status = 'active'
RETURNING c.id;

-- name: DeactivateMembers :exec
UPDATE couple_members SET active = false WHERE couple_id = $1 AND active;
