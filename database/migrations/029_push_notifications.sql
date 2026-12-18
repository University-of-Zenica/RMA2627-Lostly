CREATE TABLE push_tokens (
    token TEXT PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    registered_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX push_tokens_user_idx ON push_tokens(user_id);

CREATE TABLE push_deliveries (
    token TEXT NOT NULL REFERENCES push_tokens(token) ON DELETE CASCADE,
    user_id UUID NOT NULL,
    notification_key TEXT NOT NULL,
    claimed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    delivered BOOLEAN NOT NULL DEFAULT FALSE,
    PRIMARY KEY (token, user_id, notification_key)
);
