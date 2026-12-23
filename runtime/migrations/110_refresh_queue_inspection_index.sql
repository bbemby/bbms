-- 旧刷新任务按 id 分段检查，队列空闲时也不能反复扫描全部完成/取消历史。
CREATE INDEX IF NOT EXISTS idx_refresh_queue_inspect
  ON refresh_queue(id) WHERE status IN ('pending', 'failed');
