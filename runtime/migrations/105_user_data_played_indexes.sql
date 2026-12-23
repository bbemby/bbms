-- 「已播放」筛选先按用户取已播放条目（item_query_repository 的 userDataItemsSQL），
-- 部分索引只收录 played = TRUE 的行。可续播按用户取进度 > 0 的记录，沿用已有的
-- user_item_data 进度部分索引与 user_media_version_data(user_id, item_id, ...) 索引。
CREATE INDEX IF NOT EXISTS idx_user_item_data_played
  ON user_item_data(user_id, item_id)
  WHERE played = TRUE;

CREATE INDEX IF NOT EXISTS idx_user_media_version_data_played
  ON user_media_version_data(user_id, item_id)
  WHERE played = TRUE;
