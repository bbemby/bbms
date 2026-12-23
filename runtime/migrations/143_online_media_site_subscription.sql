-- 在线媒体站点记录来源订阅：订阅刷新按 (subscription_id, source_key) 对齐站点，
-- 不再用 endpoint 当订阅身份（镜像换序会重复建站、手动站点会被接管）。
-- 删除订阅时站点保留（subscription_id 置空）；source_key 为 bundle 的 official_id 或归一化 endpoint。
ALTER TABLE online_media_sites
  ADD COLUMN IF NOT EXISTS subscription_id UUID NULL REFERENCES online_media_subscriptions(id) ON DELETE SET NULL;
ALTER TABLE online_media_sites
  ADD COLUMN IF NOT EXISTS source_key TEXT NOT NULL DEFAULT '';
CREATE UNIQUE INDEX IF NOT EXISTS online_media_sites_subscription_source_key
  ON online_media_sites (subscription_id, source_key) WHERE subscription_id IS NOT NULL;
