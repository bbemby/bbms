-- online_visible_hits 的排序索引与列表排序（ORDER BY … DESC NULLS LAST / lower(name) ASC）一致，
-- 分页键可沿索引取前 N 条，不必对整个范围排序。163 的 first_seen_at DESC 索引是 NULLS FIRST，用不上。
-- 生产在 B1 上线时这张表还是空的，建索引不需要 CONCURRENTLY。
DROP INDEX IF EXISTS idx_online_visible_hits_first_seen;

CREATE INDEX IF NOT EXISTS idx_online_visible_hits_first_seen_desc
    ON online_visible_hits (scope_id, admin, first_seen_at DESC NULLS LAST, lower(name) DESC NULLS LAST, public_id);

CREATE INDEX IF NOT EXISTS idx_online_visible_hits_updated_desc
    ON online_visible_hits (scope_id, admin, (COALESCE(upstream_updated_at, first_seen_at)) DESC NULLS LAST, first_seen_at DESC NULLS LAST);

CREATE INDEX IF NOT EXISTS idx_online_visible_hits_name
    ON online_visible_hits (scope_id, admin, lower(name), public_id);
