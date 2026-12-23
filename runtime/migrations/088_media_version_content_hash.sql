-- 媒体文件内容指纹，用于"确定重复"的判定。
--
-- 没有指纹就无法断言两个文件内容相同，任何自动删除都只是猜测。采用分段哈希
-- （SHA256(首 1MB + 尾 1MB + 文件字节数)）而非全文件：40GB 的片子也只读 2MB，
-- 可以在扫描/ingest 时顺带算，成本近乎为零，碰撞概率对媒体库场景完全够用。
--
-- 注意：分段哈希相同 ≠ 字节级完全相同。它是"确定重复"的必要条件，配合体积相等使用；
-- 判定与分层见 internal/services/dedup.go。
ALTER TABLE media_versions ADD COLUMN IF NOT EXISTS content_hash TEXT;
ALTER TABLE media_versions ADD COLUMN IF NOT EXISTS content_hash_at TIMESTAMPTZ;

CREATE INDEX IF NOT EXISTS idx_media_versions_content_hash
  ON media_versions(content_hash) WHERE content_hash IS NOT NULL;
