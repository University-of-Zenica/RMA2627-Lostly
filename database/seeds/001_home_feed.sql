INSERT INTO users (user_id, name, email, password_hash, is_active)
VALUES (
    '00000000-0000-4000-8000-000000000001',
    'Lostly Community',
    'seed-data@lostly.local',
    'pbkdf2_sha256$210000$y4xjHsqyN1ftm6Kav7gBxg$EV30z8latspcKICY9DiFzwJLxcaLltUAeQOZcZQnU9w',
    FALSE
)
ON CONFLICT DO NOTHING;

INSERT INTO categories (category_id, name) VALUES
    ('00000000-0000-4000-8000-000000000101', 'Novčanici i torbe'),
    ('00000000-0000-4000-8000-000000000102', 'Ključevi'),
    ('00000000-0000-4000-8000-000000000103', 'Telefoni i elektronika'),
    ('00000000-0000-4000-8000-000000000104', 'Dokumenti'),
    ('00000000-0000-4000-8000-000000000105', 'Nakit'),
    ('00000000-0000-4000-8000-000000000106', 'Odjeća'),
    ('00000000-0000-4000-8000-000000000107', 'Ostalo')
ON CONFLICT DO NOTHING;

INSERT INTO groups (group_id, created_by, name, description, is_private)
VALUES
    (
        '00000000-0000-4000-8000-000000000201',
        '00000000-0000-4000-8000-000000000001',
        'FER 2026',
        'Zajednica studenata Elektrotehničkog fakulteta.',
        FALSE
    ),
    (
        '00000000-0000-4000-8000-000000000202',
        '00000000-0000-4000-8000-000000000001',
        'Sarajevo Jazz Fest',
        'Prijave izgubljenih i pronađenih stvari tokom festivala.',
        FALSE
    )
ON CONFLICT DO NOTHING;

INSERT INTO group_members (user_id, group_id, role)
VALUES
    (
        '00000000-0000-4000-8000-000000000001',
        '00000000-0000-4000-8000-000000000201',
        'member'
    ),
    (
        '00000000-0000-4000-8000-000000000001',
        '00000000-0000-4000-8000-000000000202',
        'member'
    )
ON CONFLICT DO NOTHING;

INSERT INTO events (
    event_id, group_id, name, description, start_date, end_date,
    location_lat, location_lng
)
VALUES
    (
        '00000000-0000-4000-8000-000000000301',
        '00000000-0000-4000-8000-000000000201',
        'FER 2026',
        'Akademska godina i događaji na Elektrotehničkom fakultetu.',
        '2026-01-01 00:00:00+01',
        '2026-12-31 23:59:59+01',
        43.8563,
        18.3975
    ),
    (
        '00000000-0000-4000-8000-000000000302',
        '00000000-0000-4000-8000-000000000202',
        'Sarajevo Jazz Fest',
        'Festival u centru Sarajeva.',
        '2026-11-01 00:00:00+01',
        '2026-11-10 23:59:59+01',
        43.8590,
        18.4264
    )
ON CONFLICT DO NOTHING;

INSERT INTO item_reports (
    report_id, user_id, category_id, title, description, type, status,
    created_at, location_lat, location_lng, location_name, event_id, group_id
)
VALUES
    (
        '00000000-0000-4000-8000-000000000401',
        '00000000-0000-4000-8000-000000000001',
        '00000000-0000-4000-8000-000000000101',
        'Crni kožni novčanik',
        'Pronađen crni kožni novčanik. Vlasnik može opisati sadržaj.',
        'FOUND', 'OPEN', NOW() - INTERVAL '18 minutes',
        43.8594, 18.4264, 'Ferhadija, kod Vječne vatre, Sarajevo',
        '00000000-0000-4000-8000-000000000301',
        '00000000-0000-4000-8000-000000000201'
    ),
    (
        '00000000-0000-4000-8000-000000000402',
        '00000000-0000-4000-8000-000000000001',
        '00000000-0000-4000-8000-000000000102',
        'Ključevi na crvenoj vrpci',
        'Pronađen jedan ključ na crvenoj vrpci.',
        'LOST', 'OPEN', NOW() - INTERVAL '1 hour',
        43.8558, 18.4058, 'Tramvajska stanica Marijin Dvor, Sarajevo',
        NULL, NULL
    ),
    (
        '00000000-0000-4000-8000-000000000403',
        '00000000-0000-4000-8000-000000000001',
        '00000000-0000-4000-8000-000000000101',
        'Crni novčanik s GRAS karticom',
        'Izgubljen crni novčanik s GRAS karticom.',
        'LOST', 'OPEN', NOW() - INTERVAL '2 hours',
        43.8591, 18.4310, 'Baščaršija, Sarajevo',
        '00000000-0000-4000-8000-000000000301',
        '00000000-0000-4000-8000-000000000201'
    ),
    (
        '00000000-0000-4000-8000-000000000404',
        '00000000-0000-4000-8000-000000000001',
        '00000000-0000-4000-8000-000000000101',
        'Smeđa kožna futrola za kartice',
        'Smeđa kožna futrola za kartice izgubljena u blizini Vijećnice.',
        'LOST', 'OPEN', NOW() - INTERVAL '1 day',
        43.8590, 18.4314, 'Vijećnica, Sarajevo',
        NULL, NULL
    ),
    (
        '00000000-0000-4000-8000-000000000405',
        '00000000-0000-4000-8000-000000000001',
        '00000000-0000-4000-8000-000000000101',
        'Mala crna torbica preko ramena',
        'Izgubljena mala crna torbica kod stadiona.',
        'LOST', 'OPEN', NOW() - INTERVAL '2 days',
        43.8505, 18.3882, 'Grbavica, kod stadiona, Sarajevo',
        NULL, NULL
    ),
    (
        '00000000-0000-4000-8000-000000000406',
        '00000000-0000-4000-8000-000000000001',
        '00000000-0000-4000-8000-000000000101',
        'Muški novčanik, crni, s patentom',
        'Crni muški novčanik s patentnim zatvaračem.',
        'LOST', 'OPEN', NOW() - INTERVAL '3 days',
        43.8558, 18.4058, 'Marijin Dvor, Sarajevo',
        NULL, NULL
    ),
    (
        '00000000-0000-4000-8000-000000000407',
        '00000000-0000-4000-8000-000000000001',
        '00000000-0000-4000-8000-000000000105',
        'Srebrni privjesak u obliku zvijezde',
        'Pronađen mali srebrni privjesak.',
        'FOUND', 'OPEN', NOW() - INTERVAL '4 days',
        43.8580, 18.4130, 'Skenderija, Sarajevo',
        NULL, NULL
    ),
    (
        '00000000-0000-4000-8000-000000000408',
        '00000000-0000-4000-8000-000000000001',
        '00000000-0000-4000-8000-000000000103',
        'Plavi mobilni telefon',
        'Pronađen mobilni telefon u plavoj maskici.',
        'FOUND', 'OPEN', NOW() - INTERVAL '5 days',
        43.8563, 18.3975, 'Kampus Univerziteta u Sarajevu, Sarajevo',
        '00000000-0000-4000-8000-000000000301',
        '00000000-0000-4000-8000-000000000201'
    )
ON CONFLICT DO NOTHING;

INSERT INTO matches (
    match_id, lost_report_id, found_report_id, similarity_score, status
)
VALUES (
    '00000000-0000-4000-8000-000000000501',
    '00000000-0000-4000-8000-000000000403',
    '00000000-0000-4000-8000-000000000401',
    0.8700,
    'PENDING'
)
ON CONFLICT DO NOTHING;
