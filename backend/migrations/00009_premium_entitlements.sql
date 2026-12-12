-- +goose Up
-- Entitlement del plan Premium de por vida verificado contra Google Play.
CREATE TABLE premium_entitlements (
    user_id uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    provider text NOT NULL CHECK (provider IN ('google_play')),
    product_id text NOT NULL CHECK (btrim(product_id) <> ''),
    purchase_token text NOT NULL UNIQUE CHECK (btrim(purchase_token) <> ''),
    status text NOT NULL CHECK (status IN ('active', 'revoked')),
    verified_at timestamptz NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);

-- +goose Down
DROP TABLE premium_entitlements;
