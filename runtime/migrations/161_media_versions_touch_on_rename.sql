-- 版本名（MediaSourceInfo.Name）是客户端可见字段：扫描按 Emby 约定把「目录名 - 破解」改写为「破解」时，
-- Infuse 等客户端要靠 DateModified / Etag 变化才会重拉条目。118 的 UPDATE 触发条件不含 name，
-- 改名不会推进 media_changed_at。这里把 name 加入比较；扫描的无变化 upsert 写回同名，仍不触发。
DROP TRIGGER IF EXISTS media_versions_touch_item_upd ON media_versions;
CREATE TRIGGER media_versions_touch_item_upd
AFTER UPDATE ON media_versions
FOR EACH ROW
WHEN ((OLD.item_id, OLD.file_path, OLD.name, OLD.mediainfo, OLD.chapters)
      IS DISTINCT FROM
      (NEW.item_id, NEW.file_path, NEW.name, NEW.mediainfo, NEW.chapters))
EXECUTE FUNCTION media_versions_touch_item();
