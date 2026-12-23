-- 在线片目元数据（K2）：番号/标签/片商/上映日期/评分/时长列，以及人员关联表。
-- 人员按名归一到全局 persons（迁移 055，name 唯一索引 idx_persons_name），
-- 自动复用本地演员库头像；不写 cast_members（它外键指向 items）。
ALTER TABLE online_media_titles ADD COLUMN IF NOT EXISTS code TEXT NOT NULL DEFAULT '';
ALTER TABLE online_media_titles ADD COLUMN IF NOT EXISTS tags TEXT[] NOT NULL DEFAULT '{}';
ALTER TABLE online_media_titles ADD COLUMN IF NOT EXISTS studio TEXT NOT NULL DEFAULT '';
ALTER TABLE online_media_titles ADD COLUMN IF NOT EXISTS release_date DATE;
ALTER TABLE online_media_titles ADD COLUMN IF NOT EXISTS rating NUMERIC(4,2);
ALTER TABLE online_media_titles ADD COLUMN IF NOT EXISTS runtime_seconds INTEGER;

CREATE INDEX IF NOT EXISTS idx_online_media_titles_code
  ON online_media_titles (code) WHERE code <> '';

CREATE TABLE IF NOT EXISTS online_media_title_people (
  title_id   UUID NOT NULL REFERENCES online_media_titles(id) ON DELETE CASCADE,
  person_id  UUID NOT NULL REFERENCES persons(id) ON DELETE CASCADE,
  role       TEXT NOT NULL CHECK (role IN ('Actor', 'Director')),
  sort_order SMALLINT NOT NULL DEFAULT 0,
  PRIMARY KEY (title_id, role, person_id)
);

CREATE INDEX IF NOT EXISTS idx_online_media_title_people_person
  ON online_media_title_people (person_id);

-- 元数据补全时间：enrich 任务按新规则处理过人员后记录，避免每轮重复抓取。
ALTER TABLE online_media_titles ADD COLUMN IF NOT EXISTS metadata_enriched_at TIMESTAMPTZ;
