CREATE TABLE conversations (
    conversation_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    related_item_id UUID REFERENCES item_reports(report_id) ON DELETE SET NULL,
    related_match_id UUID REFERENCES matches(match_id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT conversations_single_context_check
        CHECK (related_item_id IS NULL OR related_match_id IS NULL)
);

CREATE INDEX conversations_related_item_id_idx ON conversations(related_item_id);
CREATE INDEX conversations_related_match_id_idx ON conversations(related_match_id);
