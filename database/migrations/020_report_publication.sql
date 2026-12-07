ALTER TABLE item_reports ADD COLUMN occurred_on DATE;
ALTER TABLE item_reports ADD COLUMN occurred_time VARCHAR(10);
ALTER TABLE item_reports ADD COLUMN colors TEXT[] NOT NULL DEFAULT '{}';
ALTER TABLE item_reports ADD COLUMN location_radius_m INTEGER DEFAULT 200;
ALTER TABLE item_photos ADD COLUMN position INTEGER NOT NULL DEFAULT 0;
