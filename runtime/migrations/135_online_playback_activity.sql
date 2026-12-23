ALTER TABLE playback_activity
  ADD COLUMN IF NOT EXISTS online_item JSONB;

ALTER TABLE online_media_progress
  ADD COLUMN IF NOT EXISTS play_count INTEGER NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS report_stopped BOOLEAN NOT NULL DEFAULT FALSE;

UPDATE online_media_progress SET play_count = 1 WHERE completed AND play_count = 0;

UPDATE online_media_progress SET position_ms = 0
WHERE position_ms > 0 AND (completed OR position_ms < 5000);
