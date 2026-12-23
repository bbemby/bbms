-- Ranking Provider 对 poster/thumb 的命名不保证对应固定方向。
-- auto 由核验页抽样判断；poster/thumb 允许管理员按 Connector 覆盖。
ALTER TABLE ranking_connectors
  ADD COLUMN IF NOT EXISTS presentation_image_preference VARCHAR(16) NOT NULL DEFAULT 'auto'
  CHECK (presentation_image_preference IN ('auto', 'poster', 'thumb'));
