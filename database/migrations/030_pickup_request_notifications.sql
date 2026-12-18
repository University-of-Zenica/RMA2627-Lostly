-- Finders are notified about new pickup requests, and the requester's
-- accepted or declined notification names the next step.
CREATE OR REPLACE VIEW notification_feed AS
SELECT r.user_id, 'match:' || m.match_id AS notification_key,
       'match' AS kind, r.report_id,
       'Novo poklapanje' || COALESCE(', ' || ROUND(m.similarity_score * 100) || '%', '') AS title,
       'za vašu prijavu „' || r.title || '“' AS body,
       m.created_at
FROM matches m JOIN item_reports r ON r.report_id IN (m.lost_report_id, m.found_report_id)
WHERE r.status = 'OPEN'
UNION ALL
SELECT p.user_id, 'pickup:' || p.request_id || ':' || p.status,
       CASE WHEN p.status = 'ACCEPTED' THEN 'accepted' ELSE 'rejected' END,
       r.report_id,
       CASE WHEN p.status = 'ACCEPTED' THEN 'Zahtjev prihvaćen.' ELSE 'Zahtjev odbijen.' END,
       CASE WHEN p.status = 'ACCEPTED'
            THEN 'za „' || r.title || '“. Dogovorite preuzimanje u porukama.'
            ELSE 'za „' || r.title || '“. Pronalazač nije potvrdio vlasništvo.' END,
       COALESCE(p.status_changed_at, p.created_at)
FROM pickup_requests p JOIN matches m USING (match_id)
JOIN item_reports r ON r.report_id IN (m.lost_report_id, m.found_report_id) AND r.user_id = p.user_id
WHERE p.status IN ('ACCEPTED', 'REJECTED')
UNION ALL
SELECT found.user_id, 'request:' || p.request_id, 'request', found.report_id,
       'Novi zahtjev za preuzimanje.',
       SPLIT_PART(u.name, ' ', 1) || ' traži „' || found.title || '“.',
       p.created_at
FROM pickup_requests p JOIN matches m USING (match_id)
JOIN item_reports found ON found.report_id = m.found_report_id
JOIN users u ON u.user_id = p.user_id
WHERE p.status = 'PENDING' AND found.status = 'OPEN'
UNION ALL
SELECT cm.user_id, 'message:' || m.message_id, 'message', NULL::uuid,
       SPLIT_PART(u.name, ' ', 1) || CASE WHEN SPLIT_PART(u.name, ' ', 2) <> ''
         THEN ' ' || LEFT(SPLIT_PART(u.name, ' ', 2), 1) || '.' ELSE '' END,
       'vam je poslao poruku: „' || LEFT(m.content, 100) || '“', m.sent_at
FROM messages m JOIN conversation_members cm USING (conversation_id)
JOIN users u ON u.user_id = m.sender_id
WHERE cm.user_id <> m.sender_id
UNION ALL
SELECT r.user_id, 'reminder:' || r.report_id, 'reminder', r.report_id,
       'Prijava je otvorena 30 dana.', 'Da li je „' || r.title || '“ još uvijek aktivna?',
       r.created_at + INTERVAL '30 days'
FROM item_reports r
WHERE r.status = 'OPEN' AND r.created_at <= NOW() - INTERVAL '30 days';
