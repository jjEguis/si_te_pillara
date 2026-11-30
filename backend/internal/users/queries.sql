-- name: CreateUser :one
INSERT INTO users (email, display_name)
VALUES ($1, $2)
RETURNING id, email, display_name, created_at;

-- name: GetUser :one
SELECT id, email, display_name, created_at FROM users WHERE id = $1;

-- name: GetUserByEmail :one
SELECT id, email, display_name, created_at FROM users WHERE email = $1;

-- name: RenameUser :one
UPDATE users SET display_name = $2 WHERE id = $1
RETURNING id, email, display_name, created_at;

-- name: LockUser :one
SELECT id FROM users WHERE id = $1 FOR NO KEY UPDATE;
