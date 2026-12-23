-- 历史 TIMESTAMP 值按 Asia/Shanghai 墙上时间解释，再转为绝对时间。
DROP VIEW IF EXISTS "PlaybackActivity";

ALTER TABLE playback_activity
  ALTER COLUMN date_created TYPE TIMESTAMPTZ
  USING date_created AT TIME ZONE 'Asia/Shanghai';

ALTER TABLE playback_activity
  ALTER COLUMN date_created SET DEFAULT NOW();

-- 重建当前 Playback Reporting 兼容视图。
CREATE VIEW "PlaybackActivity" AS
SELECT
  id,
  date_created AS "DateCreated",
  user_id::text AS "UserId",
  item_id::text AS "ItemId",
  item_type AS "ItemType",
  item_name AS "ItemName",
  play_method AS "PlaybackMethod",
  client_name AS "ClientName",
  device_name AS "DeviceName",
  play_duration AS "PlayDuration",
  0 AS "PauseDuration",
  client_ip AS "ClientIp",
  client_ip AS "RemoteAddress",
  series_name AS "SeriesName"
FROM playback_activity;
