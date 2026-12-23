-- 撤销迁移 104：实际库里 99.6% 的版本(STRM 从未探测)都满足「待探测」，部分索引几乎覆盖全表，
-- 起不到过滤作用；逐行调用不可内联的 SQL 函数，计数反而从约 300ms 变成 1.5s，
-- 每次写 media_versions 还要多算一次函数。判定回到 Go 里的内联写法(首个条件即短路)。
DROP INDEX IF EXISTS idx_media_versions_needs_probe;
DROP FUNCTION IF EXISTS media_version_needs_probe(jsonb, text, jsonb);
