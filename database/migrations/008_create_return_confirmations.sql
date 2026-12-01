-- UNIQUE(request_id) enforces the 1:1 relationship shown in the diagram.
CREATE TABLE return_confirmations (
    confirmation_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    request_id UUID NOT NULL UNIQUE REFERENCES pickup_requests(request_id) ON DELETE CASCADE,
    confirmed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    photo_url TEXT
);
