-- 在线可见性物化（B1）一致性修正：
-- 1. 组主条目按「任一可见库」的成员可见性挑选，改一个库的规则、开关或被引用的聚合分类，可能改变
--    其他库里分组的主条目：这三类变更改为标脏全部范围。
-- 2. 脏键已在队列里时 ON CONFLICT DO NOTHING 不加锁，后台可能用早于未提交写入的快照处理并删掉它；
--    改为 DO UPDATE，未提交的写入持有该行锁，后台的 SKIP LOCKED 会等它提交后再处理。
-- 3. online_visible_state.drained_at：后台最近一次排空脏键队列的时间（取事务开始时间，偏保守），
--    读路径要求它足够新，后台停摆、积压或回滚后前滚时自动回到原 SQL。
-- 4. 范围行保存按类型的条数，读路径不必每次 count(*)。

CREATE OR REPLACE FUNCTION online_visible_queue_key(key UUID) RETURNS VOID
LANGUAGE sql AS $$
    INSERT INTO online_visible_dirty_keys (hit_key) VALUES (key)
    ON CONFLICT (hit_key) DO UPDATE SET queued_at = EXCLUDED.queued_at
$$;

CREATE OR REPLACE FUNCTION online_visible_title_category_changed() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO online_visible_dirty_keys (hit_key)
    SELECT COALESCE(title.group_id, title.id) FROM online_media_titles title
     WHERE title.id = CASE WHEN TG_OP = 'DELETE' THEN OLD.title_id ELSE NEW.title_id END
    ON CONFLICT (hit_key) DO UPDATE SET queued_at = EXCLUDED.queued_at;
    RETURN NULL;
END $$;

CREATE OR REPLACE FUNCTION online_visible_library_changed() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM online_visible_mark_scopes(NULL);
    RETURN NULL;
END $$;

CREATE OR REPLACE FUNCTION online_visible_rule_changed() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM online_visible_mark_scopes(NULL);
    RETURN NULL;
END $$;

CREATE OR REPLACE FUNCTION online_visible_category_changed() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM online_media_library_rules rule
        WHERE (TG_OP <> 'INSERT' AND rule.site_id = OLD.site_id AND rule.category_id = OLD.external_id)
           OR (TG_OP <> 'DELETE' AND rule.site_id = NEW.site_id AND rule.category_id = NEW.external_id)) THEN
        PERFORM online_visible_mark_scopes(NULL);
    END IF;
    RETURN NULL;
END $$;

CREATE TABLE IF NOT EXISTS online_visible_state (
    id         BOOLEAN PRIMARY KEY DEFAULT TRUE CHECK (id),
    drained_at TIMESTAMPTZ
);
INSERT INTO online_visible_state (id) VALUES (TRUE) ON CONFLICT DO NOTHING;

ALTER TABLE online_visible_scopes ADD COLUMN IF NOT EXISTS movie_count BIGINT NOT NULL DEFAULT 0;
ALTER TABLE online_visible_scopes ADD COLUMN IF NOT EXISTS series_count BIGINT NOT NULL DEFAULT 0;
