-- 在线片目入库通知（K4）：library.new 出站 webhook 的认领标记，
-- 语义与本地 items.library_new_notified_at 一致（UPDATE ... WHERE notified_at IS NULL RETURNING 抢占，多节点安全）。
ALTER TABLE online_media_titles ADD COLUMN IF NOT EXISTS library_new_notified_at TIMESTAMPTZ;
ALTER TABLE online_media_playables ADD COLUMN IF NOT EXISTS library_new_notified_at TIMESTAMPTZ;

-- 候选扫描只命中未通知行：基线之后未通知行很少，部分索引长期保持小体积。
CREATE INDEX IF NOT EXISTS idx_online_media_titles_library_new
  ON online_media_titles (first_seen_at) WHERE library_new_notified_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_online_media_playables_library_new
  ON online_media_playables (title_id) WHERE library_new_notified_at IS NULL;

-- 基线：迁移上线时把存量片目与分集全部标记为已通知（只打标记、不发事件），
-- 之后同步新出现的片目才是候选。新站点首次同步完成、站点重新启用、换域名时由业务侧同样打基线。
UPDATE online_media_titles SET library_new_notified_at = NOW() WHERE library_new_notified_at IS NULL;
UPDATE online_media_playables SET library_new_notified_at = NOW() WHERE library_new_notified_at IS NULL;
