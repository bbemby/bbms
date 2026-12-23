ALTER TABLE online_media_sites
  ADD COLUMN IF NOT EXISTS kind TEXT NOT NULL DEFAULT 'cms',
  ADD COLUMN IF NOT EXISTS config JSONB NOT NULL DEFAULT '{}'::jsonb,
  ADD COLUMN IF NOT EXISTS mature BOOLEAN NOT NULL DEFAULT FALSE,
  ADD COLUMN IF NOT EXISTS sync_mode TEXT NOT NULL DEFAULT 'recent',
  ADD COLUMN IF NOT EXISTS sync_pages INTEGER NOT NULL DEFAULT 20,
  ADD COLUMN IF NOT EXISTS sync_status TEXT NOT NULL DEFAULT 'idle',
  ADD COLUMN IF NOT EXISTS sync_error TEXT NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS last_synced_at TIMESTAMPTZ DEFAULT NULL;

CREATE TABLE IF NOT EXISTS online_media_categories (
  site_id UUID NOT NULL REFERENCES online_media_sites(id) ON DELETE CASCADE,
  external_id TEXT NOT NULL,
  name TEXT NOT NULL DEFAULT '',
  sort_order INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (site_id, external_id)
);

ALTER TABLE online_media_titles
  ADD COLUMN IF NOT EXISTS category_id TEXT NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS category_name TEXT NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS poster_url TEXT NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS poster_transform TEXT NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS summary TEXT NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS region TEXT NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS remarks TEXT NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS upstream_updated_at TIMESTAMPTZ DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS first_seen_at TIMESTAMPTZ NOT NULL DEFAULT NOW();

CREATE INDEX IF NOT EXISTS idx_online_media_titles_site_category
  ON online_media_titles (site_id, category_id);

CREATE INDEX IF NOT EXISTS idx_online_media_titles_first_seen
  ON online_media_titles (first_seen_at DESC);

CREATE INDEX IF NOT EXISTS idx_online_media_titles_name_trgm
  ON online_media_titles USING gin (name gin_trgm_ops);
