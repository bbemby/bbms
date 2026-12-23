-- 与监控热路径的 COLLATE "C" 字面范围查询配套，支持参数化查询。
CREATE INDEX IF NOT EXISTS idx_items_type_path_c ON items(type, file_path COLLATE "C");
CREATE INDEX IF NOT EXISTS idx_media_versions_nonprimary_path_c
  ON media_versions(file_path COLLATE "C") WHERE NOT is_primary;
CREATE INDEX IF NOT EXISTS idx_items_path_c ON items(file_path COLLATE "C");
CREATE INDEX IF NOT EXISTS idx_fs_scan_snapshot_path_c ON fs_scan_snapshot(target_path COLLATE "C");

-- PostgreSQL 不自动为外键的引用列建索引。现有 user_id 为首列的
-- 主键/索引不能高效承接按 item/version 的级联删除。
CREATE INDEX IF NOT EXISTS idx_user_item_data_item_id ON user_item_data(item_id);
CREATE INDEX IF NOT EXISTS idx_user_media_version_data_item_id ON user_media_version_data(item_id);
CREATE INDEX IF NOT EXISTS idx_user_media_version_data_version_id ON user_media_version_data(media_version_id);
