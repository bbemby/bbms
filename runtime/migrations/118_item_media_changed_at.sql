-- 条目「媒体内容」最后一次实际变化的时间：外挂字幕增删改、版本增删、探测结果/章节/路径变化。
--
-- 背景：DateModified 原先恒等于 DateCreated、Etag 恒等于条目 ID。Infuse 等会把库缓存到
-- 本地、按这两个字段做增量同步的客户端，在条目首次同步后才关联上的字幕（或补上的探测
-- 轨道）永远拿不到，播放多少次都不会出现。读侧用它推导 DateModified / Etag。
--
-- 用触发器统一维护：字幕同步、监控改名、版本写入、探测回填等写入口都不需要各自记得标记。
-- 扫描每轮都会对未变化的字幕执行 upsert（只刷新 updated_at），触发条件只比较业务字段，
-- 不会让每轮扫描都推进时间，否则客户端会反复全量重同步。
ALTER TABLE items ADD COLUMN IF NOT EXISTS media_changed_at TIMESTAMP;

-- 同时推进所属季和剧：客户端可能只在上层条目变化时才重新拉取下层分集。
-- 同一事务内重复命中同一条目时 now() 不变，IS DISTINCT FROM 避免重复写行。
CREATE OR REPLACE FUNCTION touch_item_media_changed(target UUID) RETURNS void AS $$
BEGIN
    IF target IS NULL THEN
        RETURN;
    END IF;
    UPDATE items
       SET media_changed_at = now()
     WHERE id IN (
            SELECT unnest(ARRAY[i.id, i.season_id, i.series_id])
              FROM items i
             WHERE i.id = target
           )
       AND media_changed_at IS DISTINCT FROM now();
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION external_subtitles_touch_item() RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        -- 级联删除（版本或条目被删）时上层写入方自己负责，条目本身也可能正在被删除。
        IF pg_trigger_depth() > 1 THEN
            RETURN NULL;
        END IF;
        PERFORM touch_item_media_changed(OLD.item_id);
        RETURN NULL;
    END IF;
    PERFORM touch_item_media_changed(NEW.item_id);
    IF TG_OP = 'UPDATE' AND OLD.item_id IS DISTINCT FROM NEW.item_id THEN
        PERFORM touch_item_media_changed(OLD.item_id);
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS external_subtitles_touch_item_ins_del ON external_subtitles;
CREATE TRIGGER external_subtitles_touch_item_ins_del
AFTER INSERT OR DELETE ON external_subtitles
FOR EACH ROW EXECUTE FUNCTION external_subtitles_touch_item();

DROP TRIGGER IF EXISTS external_subtitles_touch_item_upd ON external_subtitles;
CREATE TRIGGER external_subtitles_touch_item_upd
AFTER UPDATE ON external_subtitles
FOR EACH ROW
WHEN ((OLD.item_id, OLD.file_path, OLD.codec, OLD.language, OLD.title, OLD.is_default, OLD.is_forced)
      IS DISTINCT FROM
      (NEW.item_id, NEW.file_path, NEW.codec, NEW.language, NEW.title, NEW.is_default, NEW.is_forced))
EXECUTE FUNCTION external_subtitles_touch_item();

CREATE OR REPLACE FUNCTION media_versions_touch_item() RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        IF pg_trigger_depth() > 1 THEN
            RETURN NULL;
        END IF;
        PERFORM touch_item_media_changed(OLD.item_id);
        RETURN NULL;
    END IF;
    PERFORM touch_item_media_changed(NEW.item_id);
    IF TG_OP = 'UPDATE' AND OLD.item_id IS DISTINCT FROM NEW.item_id THEN
        PERFORM touch_item_media_changed(OLD.item_id);
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS media_versions_touch_item_ins_del ON media_versions;
CREATE TRIGGER media_versions_touch_item_ins_del
AFTER INSERT OR DELETE ON media_versions
FOR EACH ROW EXECUTE FUNCTION media_versions_touch_item();

DROP TRIGGER IF EXISTS media_versions_touch_item_upd ON media_versions;
CREATE TRIGGER media_versions_touch_item_upd
AFTER UPDATE ON media_versions
FOR EACH ROW
WHEN ((OLD.item_id, OLD.file_path, OLD.mediainfo, OLD.chapters)
      IS DISTINCT FROM
      (NEW.item_id, NEW.file_path, NEW.mediainfo, NEW.chapters))
EXECUTE FUNCTION media_versions_touch_item();

-- 回填：已挂外挂字幕的条目（及其季、剧）推进一次，让客户端里已经缓存了「无字幕」
-- 旧数据的分集重同步一轮。只影响带字幕的条目，其余条目的 Etag 保持不变。
UPDATE items
   SET media_changed_at = now()
 WHERE id IN (
        SELECT unnest(ARRAY[i.id, i.season_id, i.series_id])
          FROM items i
         WHERE EXISTS (SELECT 1 FROM external_subtitles es WHERE es.item_id = i.id)
       );
