-- 095: 自动重匹配使用 (updated_at, id) 复合游标。
-- 单时间戳水位在同一事务批量更新超过 LIMIT 时会永久跳过剩余条目。
CREATE INDEX IF NOT EXISTS idx_items_updated_at_id
  ON items(updated_at, id);
