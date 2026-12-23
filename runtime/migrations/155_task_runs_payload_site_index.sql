-- 在线站点同步每站子运行按 payload.site_id 查询最近记录（同步与健康页「运行记录」「上次耗时」）。
CREATE INDEX IF NOT EXISTS idx_task_runs_payload_site
  ON task_runs ((payload->>'site_id'), kind, started_at DESC)
  WHERE payload ? 'site_id';
