CREATE TABLE matches (
    match_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lost_report_id UUID NOT NULL REFERENCES item_reports(report_id) ON DELETE CASCADE,
    found_report_id UUID NOT NULL REFERENCES item_reports(report_id) ON DELETE CASCADE,
    similarity_score NUMERIC(5, 4),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    status VARCHAR(30) NOT NULL DEFAULT 'PENDING',
    CONSTRAINT matches_distinct_reports_check CHECK (lost_report_id <> found_report_id),
    CONSTRAINT matches_similarity_score_check
        CHECK (similarity_score IS NULL OR similarity_score BETWEEN 0 AND 1),
    CONSTRAINT matches_report_pair_unique UNIQUE (lost_report_id, found_report_id)
);

CREATE INDEX matches_found_report_id_idx ON matches(found_report_id);
CREATE INDEX matches_status_idx ON matches(status);

-- The diagram shows one pickup request per match.
CREATE TABLE pickup_requests (
    request_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    match_id UUID NOT NULL UNIQUE REFERENCES matches(match_id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(user_id) ON DELETE RESTRICT,
    status VARCHAR(30) NOT NULL DEFAULT 'PENDING',
    message TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
