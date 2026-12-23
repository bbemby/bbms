-- 在线媒体源配置化：站点数据与核心解耦。
-- 1) 分类增加聚合标记，替代 SQL 中按 kind='huangguo' 的「全站」特判。
ALTER TABLE online_media_categories
  ADD COLUMN IF NOT EXISTS is_aggregate BOOLEAN NOT NULL DEFAULT FALSE;

-- 2) 存量黄果站点：把原先编译在核心里的默认值一次性回填进 config，保证升级后行为不变。
--    此后核心不再包含任何具体站点的地址、分类、密钥与发布页。
UPDATE online_media_sites
SET config = (config - 'endpoints' - 'referer' - 'publish_pages' - 'categories' - 'poster')
  || jsonb_build_object(
    'endpoints', COALESCE(NULLIF(config->'endpoints', '[]'::jsonb), jsonb_build_array(endpoint)),
    'referer', COALESCE(NULLIF(config->>'referer', ''), endpoint || '/'),
    'publish_pages', COALESCE(NULLIF(config->'publish_pages', '[]'::jsonb),
      '["https://huangguoai.pages.dev/", "https://huang-guo.pages.dev/"]'::jsonb),
    'categories', '[{"id":"all","name":"全部短剧","aggregate":true},{"id":"ai-duanju","name":"AI 短剧"},{"id":"ai-manju","name":"AI 漫剧"}]'::jsonb,
    'poster', '{"transform":"aes-cbc","key":"f5d965df75336270","iv":"97b60394abc2fbe1"}'::jsonb)
WHERE kind = 'huangguo';

-- 3) 引擎更名：huangguo -> drama-json（协议驱动名，不再绑定具体站点）。
UPDATE online_media_sites SET kind = 'drama-json' WHERE kind = 'huangguo';

UPDATE online_media_categories category
SET is_aggregate = TRUE
FROM online_media_sites site
WHERE category.site_id = site.id AND site.kind = 'drama-json' AND category.external_id = 'all';
