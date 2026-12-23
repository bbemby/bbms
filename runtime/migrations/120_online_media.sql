CREATE TABLE IF NOT EXISTS online_media_sites (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  emby_id UUID NOT NULL UNIQUE DEFAULT (('a07e0002' || substr(gen_random_uuid()::text, 9))::uuid),
  name TEXT NOT NULL,
  endpoint TEXT NOT NULL UNIQUE,
  search_action TEXT NOT NULL DEFAULT 'videolist',
  detail_action TEXT NOT NULL DEFAULT 'detail',
  media_origin TEXT NOT NULL DEFAULT '',
  media_referer TEXT NOT NULL DEFAULT '',
  enabled BOOLEAN NOT NULL DEFAULT FALSE,
  visible_to_users BOOLEAN NOT NULL DEFAULT FALSE,
  revision BIGINT NOT NULL DEFAULT 1,
  check_status TEXT NOT NULL DEFAULT 'unchecked',
  checked_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS online_media_titles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  emby_id UUID NOT NULL UNIQUE DEFAULT (('a07e0003-0000' || substr(gen_random_uuid()::text, 14))::uuid),
  site_id UUID NOT NULL REFERENCES online_media_sites(id),
  external_id TEXT NOT NULL,
  name TEXT NOT NULL,
  kind TEXT NOT NULL CHECK (kind IN ('movie', 'series')),
  year INTEGER,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (site_id, external_id)
);

CREATE TABLE IF NOT EXISTS online_media_playables (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  emby_id UUID NOT NULL UNIQUE DEFAULT (('a07e0004' || substr(gen_random_uuid()::text, 9))::uuid),
  title_id UUID NOT NULL REFERENCES online_media_titles(id) ON DELETE CASCADE,
  episode_key TEXT NOT NULL,
  name TEXT NOT NULL,
  UNIQUE (title_id, episode_key)
);

CREATE TABLE IF NOT EXISTS online_media_favorites (
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title_id UUID NOT NULL REFERENCES online_media_titles(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (user_id, title_id)
);

CREATE TABLE IF NOT EXISTS online_media_progress (
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  playable_id UUID NOT NULL REFERENCES online_media_playables(id) ON DELETE CASCADE,
  position_ms BIGINT NOT NULL CHECK (position_ms >= 0),
  completed BOOLEAN NOT NULL DEFAULT FALSE,
  line_key TEXT NOT NULL DEFAULT '',
  session_started_at TIMESTAMPTZ NOT NULL DEFAULT '-infinity',
  report_number BIGINT NOT NULL DEFAULT 0,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (user_id, playable_id)
);

CREATE INDEX IF NOT EXISTS idx_online_media_progress_recent
  ON online_media_progress (user_id, updated_at DESC) WHERE NOT completed AND position_ms > 0;

INSERT INTO online_media_sites (name, endpoint, search_action, detail_action)
SELECT DISTINCT ON (btrim(api)) name, btrim(api),
       CASE WHEN ext->>'search_ac' IN ('list', 'detail', 'videolist') THEN ext->>'search_ac' ELSE 'detail' END,
       CASE WHEN ext->>'detail_ac' IN ('detail', 'videolist') THEN ext->>'detail_ac' ELSE 'detail' END
  FROM source_providers
 WHERE runtime_kind = 'native_cms' AND provider_kind = 'cms_vod' AND btrim(api) ~* '^https?://'
 ORDER BY btrim(api), enabled DESC, id DESC
 ON CONFLICT (endpoint) DO NOTHING;
