-- 范围内容的版本号：物化行有变化时递增，读路径用它作为共享分页键缓存的一部分（换版本即失效），
-- 热请求不必每次在物化表上排序取页。
ALTER TABLE online_visible_scopes ADD COLUMN IF NOT EXISTS version BIGINT NOT NULL DEFAULT 0;
