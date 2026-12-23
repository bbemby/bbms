-- 相似推荐从库内随机 id 起顺序截取，需要 (library_id, id) 有序索引，
-- 避免对整库按 RANDOM() 排序(50 万条目时每次约 350ms)。
CREATE INDEX IF NOT EXISTS idx_items_library_id_id ON items (library_id, id);
