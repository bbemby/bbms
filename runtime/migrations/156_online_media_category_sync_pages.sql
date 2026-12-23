-- 按分类覆盖「最近 N 页」：上游分类 ID → 页数（1–500）。站点本地设置，订阅刷新不覆盖。
ALTER TABLE online_media_sites
  ADD COLUMN IF NOT EXISTS sync_category_pages JSONB NOT NULL DEFAULT '{}'::jsonb;
