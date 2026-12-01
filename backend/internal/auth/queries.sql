-- name: CreateCredentials :exec
INSERT INTO credentials (user_id, password_hash) VALUES ($1, $2);

-- name: GetPasswordHash :one
SELECT password_hash FROM credentials WHERE user_id = $1;

-- name: LockGoogleSubject :exec
SELECT pg_advisory_xact_lock(hashtextextended(sqlc.arg(subject)::text, 0));

-- name: FindGoogleAccount :one
SELECT user_id FROM google_accounts WHERE subject = $1;

-- name: CreateGoogleAccount :exec
INSERT INTO google_accounts (subject, user_id) VALUES ($1, $2);

-- name: CreateSession :one
INSERT INTO sessions (user_id, access_hash, refresh_hash, access_expires_at, expires_at)
VALUES ($1, $2, $3, statement_timestamp() + interval '15 minutes', statement_timestamp() + interval '30 days')
RETURNING access_expires_at, expires_at;

-- name: RotateSession :one
UPDATE sessions
SET access_hash = sqlc.arg(next_access_hash), refresh_hash = sqlc.arg(next_refresh_hash),
    access_expires_at = LEAST(expires_at, statement_timestamp() + interval '15 minutes')
WHERE refresh_hash = sqlc.arg(current_refresh_hash)
  AND expires_at > statement_timestamp() AND revoked_at IS NULL
RETURNING id, access_expires_at, expires_at;

-- name: FindSession :one
SELECT id, user_id FROM sessions
WHERE access_hash = $1 AND access_expires_at > statement_timestamp()
  AND expires_at > statement_timestamp() AND revoked_at IS NULL;

-- name: RevokeSession :exec
UPDATE sessions SET revoked_at = statement_timestamp() WHERE id = $1 AND revoked_at IS NULL;
