-- 每库一条补偿需求；generation 防止校准完成覆盖扫描期间的新事件。
CREATE TABLE IF NOT EXISTS file_monitor_reconcile (
  library_id UUID PRIMARY KEY REFERENCES libraries(id) ON DELETE CASCADE,
  generation BIGINT NOT NULL DEFAULT 1,
  reason TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending',
  requested_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  not_before TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  last_error TEXT NOT NULL DEFAULT ''
);
