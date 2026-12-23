-- 内嵌封面图（attached_pic）不再算作 Video 轨，读取已存探测结果时也会被过滤。
-- 对已挂外挂字幕、且旧探测结果里带封面轨的版本，外挂字幕 Index 会前移一位（如 3 → 2）。
-- 推进所属条目（及季、剧、合并主条目）的 media_changed_at，让 Infuse 等缓存了旧编号的
-- 客户端重同步一次；其余条目的 Etag 保持不变。先按 external_subtitles 收窄再解析 mediainfo。
UPDATE items
   SET media_changed_at = now()
 WHERE id IN (
        SELECT unnest(ARRAY[i.id, i.season_id, i.series_id, i.merged_to_id])
          FROM items i
         WHERE EXISTS (
                SELECT 1
                  FROM media_versions mv
                 WHERE mv.item_id = i.id
                   AND EXISTS (SELECT 1 FROM external_subtitles es WHERE es.media_version_id = mv.id)
                   AND jsonb_typeof(mv.mediainfo->'MediaStreams') = 'array'
                   AND EXISTS (
                        SELECT 1 FROM jsonb_array_elements(mv.mediainfo->'MediaStreams') AS s
                         WHERE lower(s->>'Type') = 'video'
                           AND lower(COALESCE(s->>'Codec', '')) IN ('png', 'mjpeg', 'jpeg', 'jpg', 'bmp', 'gif', 'webp'))
                   AND EXISTS (
                        SELECT 1 FROM jsonb_array_elements(mv.mediainfo->'MediaStreams') AS s
                         WHERE lower(s->>'Type') = 'video'
                           AND lower(COALESCE(s->>'Codec', '')) NOT IN ('png', 'mjpeg', 'jpeg', 'jpg', 'bmp', 'gif', 'webp'))
               )
       );
