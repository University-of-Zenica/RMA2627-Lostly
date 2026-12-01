CREATE TABLE incident_photos (
    photo_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    incident_id UUID NOT NULL REFERENCES incidents(incident_id) ON DELETE CASCADE,
    photo_url TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX incident_photos_incident_id_idx ON incident_photos(incident_id);

CREATE TABLE incident_reviews (
    review_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    incident_id UUID NOT NULL REFERENCES incidents(incident_id) ON DELETE CASCADE,
    admin_id UUID NOT NULL REFERENCES users(user_id) ON DELETE RESTRICT,
    review_note TEXT,
    review_date TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX incident_reviews_incident_id_idx ON incident_reviews(incident_id);
CREATE INDEX incident_reviews_admin_id_idx ON incident_reviews(admin_id);
