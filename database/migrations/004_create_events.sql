CREATE TABLE events (
    event_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    group_id UUID NOT NULL REFERENCES groups(group_id) ON DELETE CASCADE,
    name VARCHAR(150) NOT NULL,
    description TEXT,
    start_date TIMESTAMPTZ NOT NULL,
    end_date TIMESTAMPTZ,
    location_lat NUMERIC(9, 6),
    location_lng NUMERIC(10, 7),
    zone_polygon JSONB,
    CONSTRAINT events_valid_date_range CHECK (end_date IS NULL OR end_date >= start_date)
);
