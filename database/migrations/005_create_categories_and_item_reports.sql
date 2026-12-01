-- Supporting table inferred from ItemReports.category_id in the ER diagram.
CREATE TABLE categories (
    category_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE item_reports (
    report_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(user_id) ON DELETE RESTRICT,
    category_id UUID NOT NULL REFERENCES categories(category_id) ON DELETE RESTRICT,
    title VARCHAR(180) NOT NULL,
    description TEXT,
    type VARCHAR(10) NOT NULL,
    status VARCHAR(30) NOT NULL DEFAULT 'OPEN',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    location_lat NUMERIC(9, 6),
    location_lng NUMERIC(10, 7),
    event_id UUID REFERENCES events(event_id) ON DELETE SET NULL,
    group_id UUID REFERENCES groups(group_id) ON DELETE SET NULL,
    CONSTRAINT item_reports_type_check CHECK (type IN ('LOST', 'FOUND'))
);

CREATE INDEX item_reports_user_id_idx ON item_reports(user_id);
CREATE INDEX item_reports_category_id_idx ON item_reports(category_id);
CREATE INDEX item_reports_status_idx ON item_reports(status);
CREATE INDEX item_reports_event_id_idx ON item_reports(event_id);
CREATE INDEX item_reports_group_id_idx ON item_reports(group_id);
