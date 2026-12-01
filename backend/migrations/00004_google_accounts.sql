-- +goose Up
CREATE TABLE google_accounts (
    subject text PRIMARY KEY,
    user_id uuid NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE
);

-- +goose Down
DROP TABLE google_accounts;
