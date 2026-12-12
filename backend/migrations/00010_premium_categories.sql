-- +goose Up
-- Marca las categorías que requieren el Plan Premium y cuántas preguntas
-- se pueden probar gratis por día.
ALTER TABLE categories
    ADD COLUMN premium boolean NOT NULL DEFAULT false,
    ADD COLUMN preview_count integer NOT NULL DEFAULT 0 CHECK (preview_count >= 0);

UPDATE categories SET premium = true, preview_count = 4 WHERE slug = 'trick';
UPDATE categories SET premium = true, preview_count = 3 WHERE slug = 'unfiltered';

-- +goose Down
ALTER TABLE categories DROP COLUMN preview_count, DROP COLUMN premium;
