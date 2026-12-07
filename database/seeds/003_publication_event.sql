INSERT INTO events (event_id, group_id, name, start_date, end_date)
SELECT '00000000-0000-4000-8000-000000000303', group_id, 'Dan fakulteta',
       '2026-11-27 08:00:00+01', '2026-11-27 20:00:00+01'
FROM groups WHERE group_id = '00000000-0000-4000-8000-000000000201'
ON CONFLICT DO NOTHING;
