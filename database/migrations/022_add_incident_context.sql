ALTER TABLE incidents
    ADD COLUMN location_name TEXT,
    ADD COLUMN occurred_at TIMESTAMPTZ;

ALTER TABLE incident_photos ADD COLUMN position INTEGER NOT NULL DEFAULT 0;

CREATE VIEW incident_notification_feed AS
SELECT i.user_id,
    'incident:' || r.review_id::text AS notification_key,
    'incident'::text AS kind,
    NULL::uuid AS report_id,
    'Sigurnosna prijava je pregledana.'::text AS title,
    i.title::text AS body,
    r.review_date AS created_at
FROM incident_reviews r JOIN incidents i USING (incident_id);
