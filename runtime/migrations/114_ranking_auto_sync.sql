-- 按榜单选择远端自动更新；默认关闭，保留既有手动行为。
ALTER TABLE platform_library_bindings
  ADD COLUMN IF NOT EXISTS auto_sync_enabled BOOLEAN NOT NULL DEFAULT FALSE,
  ADD COLUMN IF NOT EXISTS sync_interval_minutes INTEGER NOT NULL DEFAULT 360
    CHECK (sync_interval_minutes IN (60, 360, 720, 1440)),
  ADD COLUMN IF NOT EXISTS next_sync_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS last_checked_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS last_remote_success_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS consecutive_failures INTEGER NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS sync_paused_reason TEXT;

CREATE INDEX IF NOT EXISTS idx_ranking_bindings_due
  ON platform_library_bindings(next_sync_at, library_id)
  WHERE auto_sync_enabled AND sync_paused_reason IS NULL;

ALTER TABLE platform_library_sync_runs
  DROP CONSTRAINT IF EXISTS platform_library_sync_runs_trigger_check;
ALTER TABLE platform_library_sync_runs
  ADD CONSTRAINT platform_library_sync_runs_trigger_check
    CHECK (trigger IN ('manual', 'rematch', 'rebind', 'override', 'auto_rematch', 'import', 'scheduled'));

UPDATE platform_library_bindings
   SET last_remote_success_at = last_success_at
 WHERE last_remote_success_at IS NULL AND last_success_at IS NOT NULL;
