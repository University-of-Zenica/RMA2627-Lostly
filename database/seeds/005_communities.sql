INSERT INTO communities (id, code, name, category, visibility, created_by)
VALUES
    (
        '00000000-0000-4000-8000-000000000a01',
        'ZAJ-FER26',
        'FER, generacija 2026',
        'university',
        'private',
        '00000000-0000-4000-8000-000000000001'
    ),
    (
        '00000000-0000-4000-8000-000000000a02',
        'ZAJ-JAZZ26',
        'Sarajevo Jazz Fest',
        'concert',
        'public',
        '00000000-0000-4000-8000-000000000001'
    ),
    (
        '00000000-0000-4000-8000-000000000a03',
        'ZAJ-BJEL12',
        'Izlet na Bjelašnicu',
        'travel',
        'private',
        '00000000-0000-4000-8000-000000000001'
    )
ON CONFLICT DO NOTHING;

INSERT INTO community_members (community_id, user_id, role)
VALUES
    ('00000000-0000-4000-8000-000000000a01', '00000000-0000-4000-8000-000000000001', 'admin'),
    ('00000000-0000-4000-8000-000000000a02', '00000000-0000-4000-8000-000000000001', 'admin'),
    ('00000000-0000-4000-8000-000000000a03', '00000000-0000-4000-8000-000000000001', 'admin')
ON CONFLICT DO NOTHING;

INSERT INTO community_invites (community_id, invite_code, slug, created_by)
VALUES (
    '00000000-0000-4000-8000-000000000a01',
    'FER7K3Q',
    'fer-7k3q',
    '00000000-0000-4000-8000-000000000001'
)
ON CONFLICT DO NOTHING;

INSERT INTO community_events (
    id, community_id, title, location_text, latitude, longitude,
    starts_at, ends_at, created_by
)
VALUES (
    '00000000-0000-4000-8000-000000000a11',
    '00000000-0000-4000-8000-000000000a01',
    'Dan fakulteta',
    'Zmaja od Bosne bb',
    43.8566,
    18.3976,
    NOW() - INTERVAL '1 day',
    NOW() + INTERVAL '30 days',
    '00000000-0000-4000-8000-000000000001'
)
ON CONFLICT DO NOTHING;
