ALTER TABLE platform_library_sync_runs
  ADD COLUMN IF NOT EXISTS queued_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS queue_order INTEGER NOT NULL DEFAULT 0;

ALTER TABLE platform_library_sync_runs
  DROP CONSTRAINT IF EXISTS platform_library_sync_runs_status_check;
ALTER TABLE platform_library_sync_runs
  ADD CONSTRAINT platform_library_sync_runs_status_check
    CHECK (status IN ('queued', 'running', 'succeeded', 'not_modified', 'failed'));

CREATE UNIQUE INDEX IF NOT EXISTS uq_ranking_sync_queue_active
  ON platform_library_sync_runs(library_id)
  WHERE queued_at IS NOT NULL AND status IN ('queued', 'running');

CREATE INDEX IF NOT EXISTS idx_ranking_sync_queue_due
  ON platform_library_sync_runs(queued_at, queue_order, id)
  WHERE status = 'queued';

CREATE INDEX IF NOT EXISTS idx_ranking_sync_queue_library
  ON platform_library_sync_runs(library_id, (status IN ('queued', 'running')) DESC, started_at DESC, id DESC)
  WHERE queued_at IS NOT NULL;
