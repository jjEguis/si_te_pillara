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

-- name: GetAvatarFlags :one
SELECT (count(*) > 0)::boolean AS has_avatar,
       (count(*) FILTER (WHERE a.source = 'upload') > 0)::boolean AS has_uploaded_avatar
FROM user_avatars a
WHERE a.user_id = $1;

-- name: SaveAvatar :exec
INSERT INTO user_avatars (user_id, source, image)
VALUES ($1, $2, $3)
ON CONFLICT (user_id, source) DO UPDATE SET image = EXCLUDED.image;

-- name: DeleteAvatar :exec
DELETE FROM user_avatars WHERE user_id = $1 AND source = $2;

-- name: GetVisibleAvatar :one
SELECT a.image
FROM user_avatars a
WHERE a.user_id = sqlc.arg(owner_id)
  AND (a.user_id = sqlc.arg(viewer_id)::uuid OR EXISTS (
    SELECT 1
    FROM couple_members mine
    JOIN couples c ON c.id = mine.couple_id AND c.status = 'active'
    JOIN couple_members other ON other.couple_id = c.id AND other.active AND other.user_id = a.user_id
    WHERE mine.user_id = sqlc.arg(viewer_id) AND mine.active
  ))
ORDER BY (a.source = 'upload') DESC
LIMIT 1;
