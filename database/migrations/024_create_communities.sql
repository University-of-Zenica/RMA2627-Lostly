CREATE TABLE communities (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(20) NOT NULL UNIQUE,
    name VARCHAR(120) NOT NULL,
    category VARCHAR(20) NOT NULL
        CHECK (category IN ('school', 'university', 'concert', 'travel', 'other')),
    visibility VARCHAR(10) NOT NULL
        CHECK (visibility IN ('public', 'private')),
    created_by UUID NOT NULL REFERENCES users(user_id) ON DELETE RESTRICT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE community_members (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    community_id UUID NOT NULL REFERENCES communities(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    role VARCHAR(10) NOT NULL DEFAULT 'member'
        CHECK (role IN ('admin', 'member')),
    joined_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT community_members_community_user_unique UNIQUE (community_id, user_id)
);

CREATE INDEX community_members_user_id_idx ON community_members(user_id);

CREATE TABLE community_invites (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    community_id UUID NOT NULL REFERENCES communities(id) ON DELETE CASCADE,
    invite_code VARCHAR(7) NOT NULL UNIQUE CHECK (LENGTH(invite_code) = 7),
    slug VARCHAR(50) NOT NULL UNIQUE,
    created_by UUID NOT NULL REFERENCES users(user_id) ON DELETE RESTRICT,
    expires_at TIMESTAMPTZ NOT NULL DEFAULT (NOW() + INTERVAL '7 days'),
    revoked_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE community_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    community_id UUID NOT NULL REFERENCES communities(id) ON DELETE CASCADE,
    title VARCHAR(150) NOT NULL,
    location_text TEXT,
    latitude NUMERIC(9, 6),
    longitude NUMERIC(10, 7),
    radius_meters INTEGER NOT NULL DEFAULT 400,
    starts_at TIMESTAMPTZ NOT NULL,
    ends_at TIMESTAMPTZ NOT NULL,
    created_by UUID NOT NULL REFERENCES users(user_id) ON DELETE RESTRICT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT community_events_valid_date_range CHECK (ends_at >= starts_at),
    CONSTRAINT community_events_positive_radius CHECK (radius_meters > 0)
);

CREATE INDEX community_events_community_id_idx ON community_events(community_id);

ALTER TABLE item_reports
    ADD COLUMN community_id UUID REFERENCES communities(id) ON DELETE SET NULL;

CREATE INDEX item_reports_community_id_idx ON item_reports(community_id);
