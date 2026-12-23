-- 名字与人物分离（K2c）：在线片目只保存清洗后的名字数组，
-- persons / online_media_title_people 由后台物化任务只为「被启用在线媒体库收录」的片目建立，
-- 避免 CMS 站点一次同步把上万演员写进全局 persons。
ALTER TABLE online_media_titles ADD COLUMN IF NOT EXISTS actor_names TEXT[] NOT NULL DEFAULT '{}';
ALTER TABLE online_media_titles ADD COLUMN IF NOT EXISTS director_names TEXT[] NOT NULL DEFAULT '{}';
ALTER TABLE online_media_titles ADD COLUMN IF NOT EXISTS people_reconciled_at TIMESTAMPTZ;

-- 存量回填：从现有 online_media_title_people + persons 按 sort_order 聚合，不丢已有数据。
UPDATE online_media_titles title SET actor_names = sub.names
FROM (
  SELECT tp.title_id, array_agg(p.name ORDER BY tp.sort_order) AS names
  FROM online_media_title_people tp
  JOIN persons p ON p.id = tp.person_id
  WHERE tp.role = 'Actor'
  GROUP BY tp.title_id
) sub
WHERE title.id = sub.title_id;

UPDATE online_media_titles title SET director_names = sub.names
FROM (
  SELECT tp.title_id, array_agg(p.name ORDER BY tp.sort_order) AS names
  FROM online_media_title_people tp
  JOIN persons p ON p.id = tp.person_id
  WHERE tp.role = 'Director'
  GROUP BY tp.title_id
) sub
WHERE title.id = sub.title_id;

-- 在线物化新建的 persons 打标，供保守清理孤儿演员使用；
-- ON CONFLICT 已存在的行不改标记，本地片库演员不受影响。
ALTER TABLE persons ADD COLUMN IF NOT EXISTS created_by_online BOOLEAN NOT NULL DEFAULT FALSE;

-- 存量标记：没有任何 cast_members 引用、只被 online_media_title_people 引用、头像为空的行
-- 视为在线同步建立（K2 起在线写入不碰 cast_members）。
UPDATE persons p SET created_by_online = TRUE
WHERE COALESCE(p.image_path, '') = ''
  AND NOT EXISTS (SELECT 1 FROM cast_members cm WHERE cm.person_id = p.id)
  AND EXISTS (SELECT 1 FROM online_media_title_people tp WHERE tp.person_id = p.id);

CREATE INDEX IF NOT EXISTS idx_persons_created_by_online ON persons (id) WHERE created_by_online;
