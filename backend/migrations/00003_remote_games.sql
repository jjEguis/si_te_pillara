-- +goose Up
CREATE TABLE games (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    couple_id uuid NOT NULL REFERENCES couples(id),
    category_id uuid NOT NULL REFERENCES categories(id),
    created_by uuid NOT NULL REFERENCES users(id),
    mode text NOT NULL CHECK (mode IN ('competitive', 'casual')),
    question_type text NOT NULL CHECK (question_type IN ('open', 'multiple', 'mixed')),
    question_count integer NOT NULL CHECK (question_count IN (5, 10, 15)),
    status text NOT NULL DEFAULT 'WAITING' CHECK (status IN ('WAITING', 'ACTIVE', 'COMPLETED', 'CANCELLED')),
    version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
    current_turn integer NOT NULL DEFAULT 0 CHECK (current_turn BETWEEN 0 AND question_count * 2),
    created_at timestamptz NOT NULL DEFAULT now(),
    completed_at timestamptz,
    CHECK ((status = 'COMPLETED') = (completed_at IS NOT NULL))
);
CREATE INDEX games_couple_history ON games (couple_id, status, created_at DESC, id DESC);

CREATE TABLE game_players (
    game_id uuid NOT NULL REFERENCES games(id) ON DELETE CASCADE,
    user_id uuid NOT NULL REFERENCES users(id),
    PRIMARY KEY (game_id, user_id)
);

CREATE TABLE turns (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    game_id uuid NOT NULL REFERENCES games(id) ON DELETE CASCADE,
    question_id uuid NOT NULL REFERENCES questions(id),
    ordinal integer NOT NULL CHECK (ordinal BETWEEN 0 AND 29),
    subject_id uuid NOT NULL,
    predictor_id uuid NOT NULL,
    status text NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'OPEN', 'REVEALED', 'ADVANCED', 'SKIPPED')),
    accepted boolean,
    CHECK (subject_id <> predictor_id),
    UNIQUE (game_id, ordinal),
    FOREIGN KEY (game_id, subject_id) REFERENCES game_players(game_id, user_id),
    FOREIGN KEY (game_id, predictor_id) REFERENCES game_players(game_id, user_id)
);

CREATE TABLE answers (
    turn_id uuid NOT NULL REFERENCES turns(id) ON DELETE CASCADE,
    user_id uuid NOT NULL REFERENCES users(id),
    option_id uuid REFERENCES question_options(id),
    answer_text text,
    created_at timestamptz NOT NULL DEFAULT now(),
    CHECK ((option_id IS NULL) <> (answer_text IS NULL)),
    CHECK (answer_text IS NULL OR char_length(answer_text) BETWEEN 1 AND 120),
    PRIMARY KEY (turn_id, user_id)
);

CREATE TABLE turn_acknowledgements (
    turn_id uuid NOT NULL REFERENCES turns(id) ON DELETE CASCADE,
    user_id uuid NOT NULL REFERENCES users(id),
    PRIMARY KEY (turn_id, user_id)
);

CREATE TABLE score_events (
    turn_id uuid NOT NULL REFERENCES turns(id) ON DELETE CASCADE,
    user_id uuid NOT NULL REFERENCES users(id),
    delta integer NOT NULL,
    reason text NOT NULL,
    CHECK ((reason = 'correct' AND delta = 1) OR (reason = 'mirror_skip' AND delta = -1)),
    PRIMARY KEY (turn_id, user_id, reason)
);

CREATE TABLE game_commands (
    user_id uuid NOT NULL REFERENCES users(id),
    key text NOT NULL,
    request_hash bytea NOT NULL CHECK (octet_length(request_hash) = 32),
    game_id uuid NOT NULL REFERENCES games(id) ON DELETE CASCADE,
    expires_at timestamptz NOT NULL DEFAULT now() + interval '24 hours',
    PRIMARY KEY (user_id, key)
);

-- +goose Down
DROP TABLE game_commands, score_events, turn_acknowledgements, answers, turns, game_players, games;
