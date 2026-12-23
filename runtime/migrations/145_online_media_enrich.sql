-- 在线片目封面/简介后台补全任务（online_media_enrich）：
-- 详情失败退避时间，24 小时内不重试；与下架标记（missing_count / unavailable_since）相互独立。
ALTER TABLE online_media_titles ADD COLUMN IF NOT EXISTS enrich_failed_at TIMESTAMPTZ;

-- 补全候选按站点取最新 N 条：COALESCE(upstream_updated_at, first_seen_at) 倒序。
CREATE INDEX IF NOT EXISTS idx_online_media_titles_enrich
  ON online_media_titles (site_id, (COALESCE(upstream_updated_at, first_seen_at)) DESC);
