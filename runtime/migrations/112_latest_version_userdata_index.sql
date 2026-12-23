-- 最近版本查询和全量用户状态聚合统一使用同一排序。
-- 原索引的 DESC 默认 NULLS FIRST，且缺少 updated_at，不能完整覆盖现有排序。
CREATE INDEX IF NOT EXISTS idx_user_media_version_data_latest
  ON user_media_version_data (
    user_id, item_id, last_played_date DESC NULLS LAST, updated_at DESC, media_version_id
  )
  INCLUDE (played, playback_position_ticks);

-- 新索引保留原有 (user_id, item_id) 前缀，替换旧索引以免进度更新维护两份相近索引。
DROP INDEX IF EXISTS idx_user_media_version_data_item;
