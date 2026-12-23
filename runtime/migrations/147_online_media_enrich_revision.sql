-- 补全标记统一（K2b）：metadata_enriched_at（迁移 146）语义改为「详情读取成功即记录」，
-- 不再仅限人员补全——详情页本就取不到简介的条目（如黑料网）补全一次后不再每轮重复抓取。
-- enrich_revision 记录补全时的站点 revision：站点规则/配置变化（revision 推进）后允许重新补全。
-- 既有已标记行 enrich_revision 取默认 0，升级后首轮会按当前 revision 重新补全一次。
ALTER TABLE online_media_titles ADD COLUMN IF NOT EXISTS enrich_revision BIGINT NOT NULL DEFAULT 0;
