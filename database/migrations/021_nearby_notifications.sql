ALTER TABLE user_settings ADD COLUMN nearby_location NUMERIC[];

CREATE VIEW nearby_notification_feed AS
SELECT s.user_id, 'nearby:' || (NOW() AT TIME ZONE 'Europe/Sarajevo')::date AS notification_key,
       'nearby' AS kind, NULL::uuid AS report_id,
       'Novi predmeti u blizini.' AS title,
       COUNT(*) || ' novih prijava u vašem području.' AS body, MAX(r.created_at) AS created_at
FROM user_settings s
JOIN item_reports r ON r.user_id <> s.user_id
LEFT JOIN groups g ON g.group_id = r.group_id
WHERE s.notify_nearby_items AND s.location_mode = 'while_using'
  AND r.status = 'OPEN' AND NOT COALESCE(g.is_private, FALSE)
  AND (r.created_at AT TIME ZONE 'Europe/Sarajevo')::date = (NOW() AT TIME ZONE 'Europe/Sarajevo')::date
  AND POWER((r.location_lat - s.nearby_location[1]) * 111.2, 2)
    + POWER((r.location_lng - s.nearby_location[2]) * 111.2 * COS(RADIANS(s.nearby_location[1])), 2) <= 9
GROUP BY s.user_id;
