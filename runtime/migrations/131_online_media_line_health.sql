CREATE TABLE IF NOT EXISTS online_media_line_health (
  site_id UUID NOT NULL REFERENCES online_media_sites(id) ON DELETE CASCADE,
  line_key TEXT NOT NULL,
  line_name TEXT NOT NULL,
  successes BIGINT NOT NULL DEFAULT 0,
  failures BIGINT NOT NULL DEFAULT 0,
  consecutive_failures BIGINT NOT NULL DEFAULT 0,
  last_success_at TIMESTAMPTZ,
  last_failure_at TIMESTAMPTZ,
  last_format TEXT NOT NULL DEFAULT '',
  recent_results TEXT NOT NULL DEFAULT '',
  reset_at TIMESTAMPTZ,
  PRIMARY KEY (site_id, line_key)
);
