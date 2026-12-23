-- 双活播放节点的持久资源清单与节点同步水位。
-- 文件本体不进入 PostgreSQL，只通过 primary 的受保护 HTTP endpoint 传输。

CREATE SEQUENCE IF NOT EXISTS cluster_asset_revision_seq;

CREATE TABLE IF NOT EXISTS cluster_assets (
  path          TEXT PRIMARY KEY,
  size_bytes    BIGINT NOT NULL DEFAULT 0,
  sha256        VARCHAR(64) NOT NULL DEFAULT '',
  mtime_ns      BIGINT NOT NULL DEFAULT 0,
  revision      BIGINT NOT NULL DEFAULT nextval('cluster_asset_revision_seq'),
  is_deleted    BOOLEAN NOT NULL DEFAULT FALSE,
  updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT cluster_assets_relative_path CHECK (
    path <> ''
    AND path NOT LIKE '/%'
    AND path NOT LIKE '../%'
    AND path NOT LIKE '%/../%'
    AND path NOT LIKE '%/..'
    AND strpos(path, E'\\') = 0
    AND (
      path LIKE 'metadata/%'
      OR path LIKE 'library-images/%'
      OR path LIKE 'images/%'
    )
  )
);

CREATE INDEX IF NOT EXISTS idx_cluster_assets_revision
  ON cluster_assets (revision);

CREATE TABLE IF NOT EXISTS cluster_nodes (
  node_id          VARCHAR(255) PRIMARY KEY,
  role             VARCHAR(20) NOT NULL CHECK (role IN ('primary', 'edge')),
  asset_cursor     BIGINT NOT NULL DEFAULT 0,
  sync_status      VARCHAR(20) NOT NULL DEFAULT 'idle',
  pending_assets   BIGINT NOT NULL DEFAULT 0,
  failed_assets    BIGINT NOT NULL DEFAULT 0,
  last_error       TEXT,
  last_sync_at     TIMESTAMPTZ,
  last_seen_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_cluster_nodes_last_seen
  ON cluster_nodes (last_seen_at DESC);
