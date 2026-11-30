-- +goose Up
CREATE TABLE users (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    email text NOT NULL UNIQUE CHECK (email <> '' AND email = lower(btrim(email))),
    display_name text NOT NULL CHECK (char_length(display_name) BETWEEN 1 AND 60),
    created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE credentials (
    user_id uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    password_hash bytea NOT NULL
);

CREATE TABLE sessions (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    access_hash bytea NOT NULL UNIQUE CHECK (octet_length(access_hash) = 32),
    refresh_hash bytea NOT NULL UNIQUE CHECK (octet_length(refresh_hash) = 32),
    access_expires_at timestamptz NOT NULL,
    expires_at timestamptz NOT NULL,
    revoked_at timestamptz,
    CHECK (access_expires_at <= expires_at)
);
CREATE INDEX sessions_user_idx ON sessions (user_id);

CREATE TABLE couples (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    status text NOT NULL CHECK (status IN ('pending', 'active', 'ended')),
    created_at timestamptz NOT NULL DEFAULT now(),
    ended_at timestamptz,
    CHECK ((status = 'ended') = (ended_at IS NOT NULL))
);

CREATE TABLE couple_members (
    couple_id uuid NOT NULL REFERENCES couples(id),
    user_id uuid NOT NULL REFERENCES users(id),
    active boolean NOT NULL DEFAULT true,
    PRIMARY KEY (couple_id, user_id)
);
CREATE UNIQUE INDEX couple_members_one_active ON couple_members (user_id) WHERE active;

CREATE TABLE invitations (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    couple_id uuid NOT NULL UNIQUE REFERENCES couples(id),
    created_by uuid NOT NULL REFERENCES users(id),
    code_hash bytea NOT NULL UNIQUE CHECK (octet_length(code_hash) = 32),
    expires_at timestamptz NOT NULL,
    used_at timestamptz
);
CREATE INDEX invitations_creator_idx ON invitations (created_by);

CREATE TABLE categories (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    slug text NOT NULL UNIQUE,
    title text NOT NULL,
    description text NOT NULL,
    position integer NOT NULL UNIQUE CHECK (position > 0),
    active boolean NOT NULL DEFAULT true
);

CREATE TABLE questions (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    category_id uuid NOT NULL REFERENCES categories(id),
    slug text NOT NULL,
    version integer NOT NULL CHECK (version > 0),
    prompt text NOT NULL CHECK (btrim(prompt) <> ''),
    type text NOT NULL CHECK (type IN ('open', 'multiple')),
    active boolean NOT NULL DEFAULT true,
    UNIQUE (category_id, slug, version)
);
CREATE UNIQUE INDEX questions_one_active_version ON questions (category_id, slug) WHERE active;

CREATE TABLE question_options (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    question_id uuid NOT NULL REFERENCES questions(id),
    label text NOT NULL CHECK (btrim(label) <> ''),
    position integer NOT NULL CHECK (position > 0),
    UNIQUE (question_id, position)
);

-- +goose Down
DROP TABLE question_options, questions, categories, invitations, couple_members, couples, sessions, credentials, users;
