-- 单库按入库时间倒序分页（首页「最新」行、Infuse 按 DateCreated 浏览）：
-- 现有 (library_id, type, created_at) 索引在 type IN (多个类型) 时不能有序扫描，大库要全表扫描再排序。
-- 按 (library_id, created_at) 有序扫描，类型作过滤条件，取满一页即停。
CREATE INDEX IF NOT EXISTS idx_items_library_created ON items (library_id, created_at DESC);
