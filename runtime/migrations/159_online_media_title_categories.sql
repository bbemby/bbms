-- 片目与上游分类改为多对多：同一片目在上游常同时挂在多个分类下（如 WordPress 站「今日吃瓜」几乎收录全站），
-- 原来 online_media_titles.category_id 只存一个、按最后一次见到的分类覆盖，全量同步翻某个大分类时
-- 会把其他分类的片目全部改写过去，库归属与分类片目数随同步进度来回跳。
-- 现在每见到一次「片目出现在某分类」就记一条关系，只增不抢；库归属、分类片目数、分类筛选都按关系表判定。
-- online_media_titles.category_id / category_name 保留为首个分类，只作展示（Genre、片目卡片）。
CREATE TABLE IF NOT EXISTS online_media_title_categories (
  title_id UUID NOT NULL REFERENCES online_media_titles(id) ON DELETE CASCADE,
  site_id UUID NOT NULL REFERENCES online_media_sites(id) ON DELETE CASCADE,
  category_id TEXT NOT NULL CHECK (category_id <> ''),
  PRIMARY KEY (title_id, category_id)
);

-- 分类片目数、按分类筛选、库规则匹配按 (站点, 分类) 找片目。
CREATE INDEX IF NOT EXISTS idx_online_media_title_categories_site_category
  ON online_media_title_categories (site_id, category_id, title_id);

-- 存量：每个片目当前记录的分类先成为一条关系，其余分类由之后的同步补齐。
INSERT INTO online_media_title_categories (title_id, site_id, category_id)
SELECT id, site_id, category_id FROM online_media_titles WHERE category_id <> ''
ON CONFLICT DO NOTHING;
