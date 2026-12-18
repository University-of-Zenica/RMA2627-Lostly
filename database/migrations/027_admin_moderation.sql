CREATE TABLE report_flags (
    flag_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    report_id UUID NOT NULL REFERENCES item_reports(report_id),
    user_id UUID NOT NULL REFERENCES users(user_id),
    reason TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'OPEN',
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX report_flags_open_unique ON report_flags(report_id, user_id)
    WHERE status = 'OPEN';

CREATE TABLE user_warnings (
    warning_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(user_id),
    admin_id UUID NOT NULL REFERENCES users(user_id),
    reason TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
ALTER TABLE users ADD COLUMN suspended BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE incident_reviews ADD COLUMN action TEXT;

CREATE VIEW warning_notification_feed AS
SELECT user_id, 'warning:' || warning_id::text AS notification_key,
    'warning'::text AS kind, NULL::uuid AS report_id,
    'Upozorenje administratora'::text AS title, reason AS body, created_at
FROM user_warnings;

CREATE OR REPLACE VIEW incident_notification_feed AS
SELECT i.user_id, 'incident:' || r.review_id::text AS notification_key,
    'incident'::text AS kind, NULL::uuid AS report_id,
    CASE WHEN r.action = 'request_info' THEN 'Potrebni su dodatni podaci.'
         ELSE 'Sigurnosna prijava je pregledana.' END::text AS title,
    CASE WHEN r.action = 'request_info' THEN COALESCE(NULLIF(r.review_note, 'request_info'), i.title)
         ELSE i.title END::text AS body,
    r.review_date AS created_at
FROM incident_reviews r JOIN incidents i USING (incident_id);
