-- Demo zona oko Ferhadije. Datumi se računaju od danas da događaj uvijek traje.
UPDATE events
SET location_lat = 43.8590,
    location_lng = 18.4250,
    zone_radius_m = 400,
    start_date = NOW() - INTERVAL '1 day',
    end_date = NOW() + INTERVAL '30 days'
WHERE event_id = '00000000-0000-4000-8000-000000000303';
