ALTER TABLE online_media_categories
  ADD COLUMN IF NOT EXISTS kind TEXT NOT NULL DEFAULT '';

CREATE INDEX IF NOT EXISTS idx_online_media_categories_kind
  ON online_media_categories (site_id, kind);
