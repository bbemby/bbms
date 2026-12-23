-- 「是否需要重新探测」原本是 Go 里拼的 SQL 片段，每次计数都要整表逐行解析 JSONB
-- （15 万版本时单次约 300ms）。封装成 IMMUTABLE 函数后可建部分索引，只收录待探测的行，
-- 计数和 ListProbeTargets 只需扫这部分。
--
-- 判定口径（与原片段一致）：有媒体信息字段不代表已完成探测，空轨道、未知字段和旧的跨集
-- JSON 都需重探；真实 ffprobe 成功后即使没有字幕/章节，或远程目标没有 Size/Bitrate，
-- 仍是有效结果。
--
-- 函数体含 EXISTS 子查询，规划器不会内联，索引谓词与查询里的函数调用保持同一形式才能匹配：
-- 查询侧必须写成 media_version_needs_probe(mv.mediainfo, mv.file_path, mv.chapters)。
CREATE OR REPLACE FUNCTION media_version_needs_probe(mediainfo jsonb, file_path text, chapters jsonb)
RETURNS boolean
LANGUAGE sql
IMMUTABLE
PARALLEL SAFE
AS $$
    SELECT COALESCE(mediainfo->'BbmsProbe'->>'Version', '') <> '1'
        OR COALESCE(mediainfo->'BbmsProbe'->>'FilePath', '') <> file_path
        OR NULLIF(mediainfo->'BbmsProbe'->>'InputSignature', '') IS NULL
        OR CASE WHEN jsonb_typeof(mediainfo->'MediaStreams') = 'array' THEN
            NOT EXISTS (
                SELECT 1
                  FROM jsonb_array_elements(mediainfo->'MediaStreams') AS stream
                 WHERE stream->>'Type' IN ('Video', 'Audio')
                   AND NULLIF(stream->>'Codec', '') IS NOT NULL
                   AND jsonb_typeof(stream->'Index') = 'number'
            )
           ELSE TRUE END
        OR jsonb_typeof(chapters) IS DISTINCT FROM 'array'
$$;

CREATE INDEX IF NOT EXISTS idx_media_versions_needs_probe
    ON media_versions (id)
    WHERE media_version_needs_probe(mediainfo, file_path, chapters);
