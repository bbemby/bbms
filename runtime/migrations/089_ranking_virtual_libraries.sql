-- 089: 显式成员型虚拟库与通用排行榜 Connector
--
-- 规则型虚拟库继续由 dimension/match_values 动态查询；显式成员型虚拟库只读取
-- platform_library_members。外部榜单当前快照、匹配结果和人工关联使用独立表，
-- 不与 TVBox 在线源体系共享数据。

ALTER TABLE platform_libraries
  ADD COLUMN IF NOT EXISTS membership_mode VARCHAR(20) NOT NULL DEFAULT 'rule';

ALTER TABLE platform_libraries
  DROP CONSTRAINT IF EXISTS platform_libraries_membership_mode_check;
ALTER TABLE platform_libraries
  ADD CONSTRAINT platform_libraries_membership_mode_check
  CHECK (membership_mode IN ('rule', 'explicit'));

CREATE TABLE IF NOT EXISTS platform_library_members (
  library_id UUID NOT NULL REFERENCES platform_libraries(id) ON DELETE CASCADE,
  item_id UUID NOT NULL REFERENCES items(id) ON DELETE CASCADE,
  position INTEGER NOT NULL CHECK (position > 0),
  origin VARCHAR(20) NOT NULL DEFAULT 'manual' CHECK (origin IN ('manual', 'external')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (library_id, item_id),
  UNIQUE (library_id, position)
);

CREATE INDEX IF NOT EXISTS idx_platform_library_members_item
  ON platform_library_members(item_id);

CREATE TABLE IF NOT EXISTS ranking_connectors (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  base_url TEXT NOT NULL,
  auth_type VARCHAR(20) NOT NULL DEFAULT 'bearer' CHECK (auth_type IN ('none', 'bearer')),
  auth_secret TEXT,
  timeout_seconds INTEGER NOT NULL DEFAULT 15 CHECK (timeout_seconds BETWEEN 1 AND 60),
  enabled BOOLEAN NOT NULL DEFAULT TRUE,
  last_probe_status VARCHAR(20) CHECK (last_probe_status IS NULL OR last_probe_status IN ('healthy', 'failed')),
  last_probe_error TEXT,
  last_probed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS platform_library_bindings (
  library_id UUID PRIMARY KEY REFERENCES platform_libraries(id) ON DELETE CASCADE,
  connector_id UUID NOT NULL REFERENCES ranking_connectors(id) ON DELETE RESTRICT,
  list_key VARCHAR(128) NOT NULL,
  etag TEXT,
  last_snapshot_version TEXT,
  last_content_hash TEXT,
  last_collected_at TIMESTAMPTZ,
  last_entry_count INTEGER NOT NULL DEFAULT 0 CHECK (last_entry_count >= 0),
  last_success_at TIMESTAMPTZ,
  last_error TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_platform_library_bindings_connector
  ON platform_library_bindings(connector_id);

CREATE TABLE IF NOT EXISTS platform_library_external_entries (
  library_id UUID NOT NULL REFERENCES platform_libraries(id) ON DELETE CASCADE,
  entry_key TEXT NOT NULL,
  position INTEGER NOT NULL CHECK (position > 0),
  media_type VARCHAR(20) NOT NULL CHECK (media_type IN ('movie', 'series')),
  title TEXT NOT NULL,
  original_title TEXT,
  production_year INTEGER CHECK (production_year IS NULL OR production_year BETWEEN 1870 AND 2100),
  external_ids JSONB NOT NULL DEFAULT '{}'::jsonb,
  catalog_number TEXT,
  match_status VARCHAR(20) NOT NULL CHECK (match_status IN ('matched', 'missing', 'ambiguous')),
  match_method VARCHAR(30) NOT NULL CHECK (match_method IN ('manual', 'external_id', 'catalog_number', 'none')),
  matched_item_id UUID REFERENCES items(id) ON DELETE SET NULL,
  candidate_item_ids UUID[] NOT NULL DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (library_id, entry_key),
  UNIQUE (library_id, position)
);

CREATE INDEX IF NOT EXISTS idx_platform_library_entries_status
  ON platform_library_external_entries(library_id, match_status, position);
CREATE INDEX IF NOT EXISTS idx_platform_library_entries_item
  ON platform_library_external_entries(matched_item_id)
  WHERE matched_item_id IS NOT NULL;

CREATE TABLE IF NOT EXISTS platform_library_match_overrides (
  library_id UUID NOT NULL REFERENCES platform_libraries(id) ON DELETE CASCADE,
  entry_key TEXT NOT NULL,
  item_id UUID NOT NULL REFERENCES items(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (library_id, entry_key)
);

CREATE INDEX IF NOT EXISTS idx_platform_library_overrides_item
  ON platform_library_match_overrides(item_id);
