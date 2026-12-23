-- 在线新入库虚拟库：记录片目最近一次被后台同步发现的时间（片目本身首次入库，或剧集同步到新分集）。
-- 口径与入库通知一致：只有站点完成首次同步后由后台同步写入的新片目 / 新分集才推进；
-- 首次同步建底账、浏览 / 搜索 / 详情顺带写入的保持 NULL。
-- 存量不回填：已认领的通知分不清当初是同步发现还是基线，升级后从下一次同步起积累。
ALTER TABLE online_media_titles ADD COLUMN IF NOT EXISTS sync_activity_at TIMESTAMPTZ;

-- 首页 Latest 热路径按活动时间倒序取前 N：部分索引只含同步发现过的片目。
CREATE INDEX IF NOT EXISTS idx_online_media_titles_sync_activity
  ON online_media_titles (sync_activity_at DESC, id DESC) WHERE sync_activity_at IS NOT NULL;
