CREATE TABLE incidents (
    incident_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(user_id) ON DELETE RESTRICT,
    report_id UUID REFERENCES item_reports(report_id) ON DELETE SET NULL,
    title VARCHAR(180) NOT NULL,
    description TEXT,
    type VARCHAR(30) NOT NULL,
    location_lat NUMERIC(9, 6),
    location_lng NUMERIC(10, 7),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    status VARCHAR(30) NOT NULL DEFAULT 'OPEN'
);

CREATE INDEX incidents_user_id_idx ON incidents(user_id);
CREATE INDEX incidents_report_id_idx ON incidents(report_id);
CREATE INDEX incidents_status_idx ON incidents(status);
