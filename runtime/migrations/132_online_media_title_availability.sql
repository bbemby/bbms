ALTER TABLE online_media_titles
  ADD COLUMN IF NOT EXISTS unavailable_since TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS missing_count INTEGER NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS first_missing_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS detail_observed_at TIMESTAMPTZ;

CREATE INDEX IF NOT EXISTS idx_online_media_titles_unavailable_site
  ON online_media_titles (site_id) WHERE unavailable_since IS NOT NULL;
