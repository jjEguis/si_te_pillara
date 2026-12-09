-- +goose Up
CREATE TABLE user_avatars (
    user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    source text NOT NULL CHECK (source IN ('upload', 'google')),
    image bytea NOT NULL,
    PRIMARY KEY (user_id, source)
);

-- +goose Down
DROP TABLE user_avatars;
