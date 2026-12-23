-- 扫描指纹快照。
--
-- 记录每个「扫描单元」(电影目录 / 平铺电影文件 / 剧集根目录)上一次成功入库时的
-- 文件系统指纹。下一次扫描或监听事件命中同一指纹,说明这个单元没有任何变化,
-- 整条入库链路(SELECT/UPDATE 封面/重写 extrafanart/UPSERT media_versions/同步字幕)
-- 可以整体跳过 —— 这是大库重复扫描慢的主因。
--
-- deep_sig / deep_at 预留给后续的「深度校验」(逐文件 size+mtime,用于发现同名原地
-- 覆盖的洗版),当前版本只写 fingerprint,保持 NULL。
CREATE TABLE IF NOT EXISTS fs_scan_snapshot (
  library_id   UUID        NOT NULL REFERENCES libraries(id) ON DELETE CASCADE,
  target_path  TEXT        NOT NULL,
  fingerprint  TEXT        NOT NULL,
  deep_sig     TEXT,
  deep_at      TIMESTAMPTZ,
  checked_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (library_id, target_path)
);

-- 删除事件按路径(及路径前缀)回收快照,与 library_id 无关,需要独立索引。
CREATE INDEX IF NOT EXISTS idx_fs_scan_snapshot_path ON fs_scan_snapshot(target_path text_pattern_ops);
