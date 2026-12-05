CREATE TABLE user_settings (
    user_id UUID PRIMARY KEY REFERENCES users(user_id) ON DELETE CASCADE,
    notify_matches BOOLEAN NOT NULL DEFAULT TRUE,
    notify_messages BOOLEAN NOT NULL DEFAULT TRUE,
    notify_request_status BOOLEAN NOT NULL DEFAULT TRUE,
    notify_nearby_items BOOLEAN NOT NULL DEFAULT FALSE,
    location_mode VARCHAR(20) NOT NULL DEFAULT 'while_using'
        CHECK (location_mode IN ('while_using', 'never')),
    theme_mode VARCHAR(20) NOT NULL DEFAULT 'system'
        CHECK (theme_mode IN ('system', 'light', 'dark')),
    language VARCHAR(10) NOT NULL DEFAULT 'bs'
        CHECK (language IN ('bs', 'en'))
);
