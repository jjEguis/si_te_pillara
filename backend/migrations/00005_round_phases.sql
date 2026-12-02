-- +goose Up
ALTER TABLE games
    ADD COLUMN phase text CHECK (phase IN ('ANSWER', 'PREDICT', 'REVIEW', 'RESULTS')),
    ADD COLUMN category_selection text CHECK (category_selection IN ('manual', 'roulette'));
CREATE INDEX games_roulette_rotation ON games (couple_id, category_id, created_at DESC)
    WHERE category_selection = 'roulette';
CREATE INDEX games_expired_details ON games (completed_at)
    WHERE phase = 'RESULTS';

-- +goose Down
DROP INDEX games_roulette_rotation;
DROP INDEX games_expired_details;
ALTER TABLE games DROP COLUMN category_selection, DROP COLUMN phase;
