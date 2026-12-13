ALTER TABLE item_reports
    ADD COLUMN community_event_id UUID
        REFERENCES community_events(id) ON DELETE SET NULL;

CREATE INDEX item_reports_community_event_id_idx
    ON item_reports(community_event_id);
