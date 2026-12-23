CREATE SEQUENCE IF NOT EXISTS online_media_site_priority_seq AS integer;

ALTER TABLE online_media_sites
  ADD COLUMN IF NOT EXISTS priority INTEGER;

WITH priorities AS (
  SELECT id, row_number() OVER (ORDER BY created_at, id)::integer AS priority
  FROM online_media_sites
)
UPDATE online_media_sites site SET priority = priorities.priority FROM priorities WHERE site.id = priorities.id AND site.priority IS NULL;

SELECT setval('online_media_site_priority_seq', GREATEST(1, COALESCE((SELECT max(priority) FROM online_media_sites), 0)),
  EXISTS (SELECT 1 FROM online_media_sites));

ALTER TABLE online_media_sites
  ALTER COLUMN priority SET DEFAULT nextval('online_media_site_priority_seq'),
  ALTER COLUMN priority SET NOT NULL;

CREATE TABLE IF NOT EXISTS online_media_title_groups (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  emby_id UUID NOT NULL UNIQUE,
  kind TEXT NOT NULL CHECK (kind IN ('movie', 'series')),
  match_key TEXT NOT NULL,
  name TEXT NOT NULL,
  year INTEGER,
  mature BOOLEAN NOT NULL,
  primary_title_id UUID REFERENCES online_media_titles(id) ON DELETE SET NULL,
  primary_manual BOOLEAN NOT NULL DEFAULT FALSE,
  locked BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE online_media_titles
  ADD COLUMN IF NOT EXISTS group_id UUID REFERENCES online_media_title_groups(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS match_key TEXT,
  ADD COLUMN IF NOT EXISTS merge_excluded BOOLEAN NOT NULL DEFAULT FALSE;

CREATE INDEX IF NOT EXISTS idx_online_media_titles_group ON online_media_titles (group_id) WHERE group_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_online_media_titles_merge_match ON online_media_titles (match_key, kind, year)
  WHERE match_key <> '' AND year > 0 AND NOT merge_excluded;
INSERT INTO system_config (key, value) VALUES ('online_media_merge_enabled', 'true') ON CONFLICT (key) DO NOTHING;
