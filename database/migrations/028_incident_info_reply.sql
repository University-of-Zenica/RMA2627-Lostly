-- Lets an administrator ask the reporter for more information about a
-- safety report, and lets the reporter answer it.
ALTER TABLE incidents
    ADD COLUMN info_request TEXT,
    ADD COLUMN info_reply TEXT,
    ADD COLUMN info_replied_at TIMESTAMPTZ;
