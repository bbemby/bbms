CREATE TABLE IF NOT EXISTS media_access_events (
  id BIGSERIAL PRIMARY KEY,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  user_id UUID REFERENCES users(id) ON DELETE SET NULL,
  user_name VARCHAR(255) NOT NULL DEFAULT '',
  identity_type VARCHAR(24) NOT NULL DEFAULT 'anonymous',
  token_fingerprint VARCHAR(16) NOT NULL DEFAULT '',
  device_id VARCHAR(255) NOT NULL DEFAULT '',
  client_name VARCHAR(255) NOT NULL DEFAULT '',
  client_ip VARCHAR(64) NOT NULL DEFAULT '',
  user_agent VARCHAR(512) NOT NULL DEFAULT '',
  item_id VARCHAR(64) NOT NULL DEFAULT '',
  media_source_id VARCHAR(64) NOT NULL DEFAULT '',
  play_session_id VARCHAR(128) NOT NULL DEFAULT '',
  request_kind VARCHAR(32) NOT NULL DEFAULT 'video',
  method VARCHAR(16) NOT NULL DEFAULT 'GET',
  range_header VARCHAR(160) NOT NULL DEFAULT '',
  status INT NOT NULL DEFAULT 0,
  bytes_out BIGINT NOT NULL DEFAULT 0,
  latency_ms BIGINT NOT NULL DEFAULT 0,
  decision VARCHAR(24) NOT NULL DEFAULT 'allowed',
  reason VARCHAR(64) NOT NULL DEFAULT '',
  logical_start BOOLEAN NOT NULL DEFAULT FALSE,
  client_reported BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE INDEX IF NOT EXISTS idx_mae_created_at ON media_access_events(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_mae_user_created ON media_access_events(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_mae_ip_created ON media_access_events(client_ip, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_mae_decision_created ON media_access_events(decision, created_at DESC);

CREATE TABLE IF NOT EXISTS media_access_daily_stats (
  day DATE NOT NULL,
  identity_key VARCHAR(160) NOT NULL,
  user_id UUID REFERENCES users(id) ON DELETE SET NULL,
  user_name VARCHAR(255) NOT NULL DEFAULT '',
  request_count BIGINT NOT NULL DEFAULT 0,
  allowed_count BIGINT NOT NULL DEFAULT 0,
  blocked_count BIGINT NOT NULL DEFAULT 0,
  bytes_out BIGINT NOT NULL DEFAULT 0,
  logical_play_count BIGINT NOT NULL DEFAULT 0,
  last_seen_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (day, identity_key)
);

CREATE INDEX IF NOT EXISTS idx_mads_user_day ON media_access_daily_stats(user_id, day DESC);

CREATE TABLE IF NOT EXISTS media_access_blocks (
  id BIGSERIAL PRIMARY KEY,
  scope_type VARCHAR(24) NOT NULL,
  scope_value VARCHAR(255) NOT NULL,
  reason VARCHAR(500) NOT NULL DEFAULT '',
  expires_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (scope_type, scope_value)
);

CREATE INDEX IF NOT EXISTS idx_mab_expires_at ON media_access_blocks(expires_at);

CREATE TABLE IF NOT EXISTS media_access_user_policies (
  user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  request_limit_per_minute INT,
  concurrent_transfer_limit INT,
  daily_bytes_limit BIGINT,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CHECK (request_limit_per_minute IS NULL OR request_limit_per_minute >= 0),
  CHECK (concurrent_transfer_limit IS NULL OR concurrent_transfer_limit >= 0),
  CHECK (daily_bytes_limit IS NULL OR daily_bytes_limit >= 0)
);
