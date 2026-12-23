-- 订阅刷新逐站明细：保存最近一次成功刷新的结果（added/updated/unchanged/conflict/skipped/removed 明细与警告）。
-- 拉取失败不覆盖该列，失败原因仍写入 last_error。
ALTER TABLE online_media_subscriptions
  ADD COLUMN IF NOT EXISTS last_result JSONB;
