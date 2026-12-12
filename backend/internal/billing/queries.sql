-- name: GetPremiumEntitlement :one
SELECT product_id, status, verified_at FROM premium_entitlements WHERE user_id = $1;

-- name: GetPremiumOwner :one
SELECT user_id FROM premium_entitlements WHERE purchase_token = $1;

-- name: UpsertPremiumEntitlement :exec
INSERT INTO premium_entitlements (user_id, provider, product_id, purchase_token, status, verified_at)
VALUES ($1, $2, $3, $4, 'active', $5)
ON CONFLICT (user_id) DO UPDATE SET
    provider = EXCLUDED.provider,
    product_id = EXCLUDED.product_id,
    purchase_token = EXCLUDED.purchase_token,
    status = 'active',
    verified_at = EXCLUDED.verified_at,
    updated_at = now();

-- name: RevokePremiumEntitlement :exec
UPDATE premium_entitlements SET status = 'revoked', updated_at = now() WHERE user_id = $1;

-- name: HasActivePremium :one
SELECT EXISTS(
    SELECT 1 FROM premium_entitlements WHERE user_id = $1 AND status = 'active'
);
