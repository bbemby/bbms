ALTER TABLE online_media_sites
  ADD COLUMN IF NOT EXISTS sync_interval_minutes INTEGER CHECK (sync_interval_minutes BETWEEN 15 AND 43200),
  ADD COLUMN IF NOT EXISTS sync_attempted_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS sync_requested BOOLEAN NOT NULL DEFAULT FALSE;
