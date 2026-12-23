CREATE TABLE IF NOT EXISTS online_media_libraries (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  emby_id UUID NOT NULL UNIQUE DEFAULT (('a07e0006' || substr(gen_random_uuid()::text, 9))::uuid),
  name TEXT NOT NULL UNIQUE,
  kind TEXT NOT NULL CHECK (kind IN ('movies', 'tvshows', 'mixed')),
  enabled BOOLEAN NOT NULL DEFAULT TRUE,
  visible_to_users BOOLEAN NOT NULL DEFAULT FALSE,
  cover_path TEXT NOT NULL DEFAULT '',
  cover_site_ids UUID[] NOT NULL DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS online_media_library_rules (
  library_id UUID NOT NULL REFERENCES online_media_libraries(id) ON DELETE CASCADE,
  site_id UUID NOT NULL REFERENCES online_media_sites(id) ON DELETE CASCADE,
  category_id TEXT NOT NULL DEFAULT '',
  PRIMARY KEY (library_id, site_id, category_id)
);

CREATE INDEX IF NOT EXISTS idx_online_media_library_rules_site_category
  ON online_media_library_rules (site_id, category_id, library_id);
