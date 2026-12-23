-- 在线可见性物化（B1）：按范围（各在线库 + 全局）× 是否管理员两种口径，保存当前可见的命中键、
-- 组主条目和列表排序列。分页键与计数改为按范围读这张表，不必每次对十几万片目重算归属与主条目。
--
-- 维护：
--   * 结构性变更（库、规则、站点、聚合分类、合并开关）由触发器在同一事务里推进范围的 dirty_seq，
--     读请求看到 dirty_seq > built_seq 时直接走原 SQL，管理改动对读者立即生效；后台随后重建该范围。
--   * 片目级变更（同步写入的片目、分类关联、组）由触发器记入 online_visible_dirty_keys，后台增量应用。
-- 本迁移只建空表与触发器，不回填；开关（system_config.online_visibility_index = off/maintain/read）
-- 默认关闭，开启 maintain 后由后台逐个范围回填。

CREATE TABLE IF NOT EXISTS online_visible_hits (
    scope_id            UUID        NOT NULL,  -- 在线库 ID；全局（不指定库）为全零 UUID
    admin               BOOLEAN     NOT NULL,
    hit_key             UUID        NOT NULL,  -- COALESCE(组 ID, 片目 ID)
    title_id            UUID,                  -- 未合并命中的片目
    group_id            UUID,
    primary_id          UUID        NOT NULL,
    kind                TEXT        NOT NULL,
    first_seen_at       TIMESTAMPTZ,
    upstream_updated_at TIMESTAMPTZ,
    name                TEXT        NOT NULL,
    year                INTEGER,
    rating              NUMERIC,
    public_id           UUID        NOT NULL,
    PRIMARY KEY (scope_id, admin, hit_key)
);

CREATE INDEX IF NOT EXISTS idx_online_visible_hits_first_seen
    ON online_visible_hits (scope_id, admin, first_seen_at DESC);

CREATE TABLE IF NOT EXISTS online_visible_scopes (
    scope_id  UUID        NOT NULL,
    admin     BOOLEAN     NOT NULL,
    dirty_seq BIGINT      NOT NULL DEFAULT 1,
    built_seq BIGINT      NOT NULL DEFAULT 0,
    built_at  TIMESTAMPTZ,
    PRIMARY KEY (scope_id, admin)
);

CREATE TABLE IF NOT EXISTS online_visible_dirty_keys (
    hit_key   UUID        PRIMARY KEY,
    queued_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 推进范围的 dirty_seq；scope_ids 为 NULL 表示全部范围，全局范围总是一并推进。
CREATE OR REPLACE FUNCTION online_visible_mark_scopes(scope_ids UUID[]) RETURNS VOID
LANGUAGE sql AS $$
    UPDATE online_visible_scopes SET dirty_seq = dirty_seq + 1
     WHERE scope_ids IS NULL OR scope_id = ANY(scope_ids)
        OR scope_id = '00000000-0000-0000-0000-000000000000'::uuid
$$;

CREATE OR REPLACE FUNCTION online_visible_queue_key(key UUID) RETURNS VOID
LANGUAGE sql AS $$
    INSERT INTO online_visible_dirty_keys (hit_key) VALUES (key) ON CONFLICT DO NOTHING
$$;

-- 片目：新增、删除，以及影响归属、主条目或排序列的字段变化。
CREATE OR REPLACE FUNCTION online_visible_title_changed() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP <> 'INSERT' THEN
        PERFORM online_visible_queue_key(COALESCE(OLD.group_id, OLD.id));
    END IF;
    IF TG_OP <> 'DELETE' THEN
        PERFORM online_visible_queue_key(COALESCE(NEW.group_id, NEW.id));
    END IF;
    RETURN NULL;
END $$;

DROP TRIGGER IF EXISTS online_visible_title_insert_delete ON online_media_titles;
CREATE TRIGGER online_visible_title_insert_delete
    AFTER INSERT OR DELETE ON online_media_titles
    FOR EACH ROW EXECUTE FUNCTION online_visible_title_changed();

DROP TRIGGER IF EXISTS online_visible_title_update ON online_media_titles;
CREATE TRIGGER online_visible_title_update
    AFTER UPDATE OF site_id, kind, name, year, rating, first_seen_at, upstream_updated_at, unavailable_since, group_id, emby_id
    ON online_media_titles
    FOR EACH ROW
    WHEN (OLD.site_id IS DISTINCT FROM NEW.site_id OR OLD.kind IS DISTINCT FROM NEW.kind
        OR OLD.name IS DISTINCT FROM NEW.name OR OLD.year IS DISTINCT FROM NEW.year
        OR OLD.rating IS DISTINCT FROM NEW.rating OR OLD.first_seen_at IS DISTINCT FROM NEW.first_seen_at
        OR OLD.upstream_updated_at IS DISTINCT FROM NEW.upstream_updated_at
        OR OLD.unavailable_since IS DISTINCT FROM NEW.unavailable_since
        OR OLD.group_id IS DISTINCT FROM NEW.group_id OR OLD.emby_id IS DISTINCT FROM NEW.emby_id)
    EXECUTE FUNCTION online_visible_title_changed();

-- 片目分类关联：决定按分类收录的规则。
CREATE OR REPLACE FUNCTION online_visible_title_category_changed() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO online_visible_dirty_keys (hit_key)
    SELECT COALESCE(title.group_id, title.id) FROM online_media_titles title
     WHERE title.id = CASE WHEN TG_OP = 'DELETE' THEN OLD.title_id ELSE NEW.title_id END
    ON CONFLICT DO NOTHING;
    RETURN NULL;
END $$;

DROP TRIGGER IF EXISTS online_visible_title_category ON online_media_title_categories;
CREATE TRIGGER online_visible_title_category
    AFTER INSERT OR DELETE OR UPDATE ON online_media_title_categories
    FOR EACH ROW EXECUTE FUNCTION online_visible_title_category_changed();

-- 合并组：主条目指定、类型、成人标记与公共 ID。
CREATE OR REPLACE FUNCTION online_visible_group_changed() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM online_visible_queue_key(CASE WHEN TG_OP = 'DELETE' THEN OLD.id ELSE NEW.id END);
    RETURN NULL;
END $$;

DROP TRIGGER IF EXISTS online_visible_group_update ON online_media_title_groups;
CREATE TRIGGER online_visible_group_update
    AFTER UPDATE OF primary_title_id, primary_manual, kind, mature, emby_id ON online_media_title_groups
    FOR EACH ROW
    WHEN (OLD.primary_title_id IS DISTINCT FROM NEW.primary_title_id OR OLD.primary_manual IS DISTINCT FROM NEW.primary_manual
        OR OLD.kind IS DISTINCT FROM NEW.kind OR OLD.mature IS DISTINCT FROM NEW.mature OR OLD.emby_id IS DISTINCT FROM NEW.emby_id)
    EXECUTE FUNCTION online_visible_group_changed();

DROP TRIGGER IF EXISTS online_visible_group_delete ON online_media_title_groups;
CREATE TRIGGER online_visible_group_delete
    AFTER DELETE ON online_media_title_groups
    FOR EACH ROW EXECUTE FUNCTION online_visible_group_changed();

-- 在线库：启用、对用户开放、允许成人内容、类型；增删也影响全局（含没有任何库时的旧口径）。
CREATE OR REPLACE FUNCTION online_visible_library_changed() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM online_visible_mark_scopes(ARRAY[CASE WHEN TG_OP = 'DELETE' THEN OLD.id ELSE NEW.id END]);
    RETURN NULL;
END $$;

DROP TRIGGER IF EXISTS online_visible_library_insert_delete ON online_media_libraries;
CREATE TRIGGER online_visible_library_insert_delete
    AFTER INSERT OR DELETE ON online_media_libraries
    FOR EACH ROW EXECUTE FUNCTION online_visible_library_changed();

DROP TRIGGER IF EXISTS online_visible_library_update ON online_media_libraries;
CREATE TRIGGER online_visible_library_update
    AFTER UPDATE OF enabled, visible_to_users, allow_mature, kind ON online_media_libraries
    FOR EACH ROW
    WHEN (OLD.enabled IS DISTINCT FROM NEW.enabled OR OLD.visible_to_users IS DISTINCT FROM NEW.visible_to_users
        OR OLD.allow_mature IS DISTINCT FROM NEW.allow_mature OR OLD.kind IS DISTINCT FROM NEW.kind)
    EXECUTE FUNCTION online_visible_library_changed();

-- 库规则。
CREATE OR REPLACE FUNCTION online_visible_rule_changed() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP <> 'INSERT' THEN
        PERFORM online_visible_mark_scopes(ARRAY[OLD.library_id]);
    END IF;
    IF TG_OP <> 'DELETE' THEN
        PERFORM online_visible_mark_scopes(ARRAY[NEW.library_id]);
    END IF;
    RETURN NULL;
END $$;

DROP TRIGGER IF EXISTS online_visible_rule ON online_media_library_rules;
CREATE TRIGGER online_visible_rule
    AFTER INSERT OR DELETE OR UPDATE ON online_media_library_rules
    FOR EACH ROW EXECUTE FUNCTION online_visible_rule_changed();

-- 站点：启用、对用户开放、成人标记、优先级（组主条目排序）。
CREATE OR REPLACE FUNCTION online_visible_site_changed() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM online_visible_mark_scopes(NULL);
    RETURN NULL;
END $$;

DROP TRIGGER IF EXISTS online_visible_site_insert_delete ON online_media_sites;
CREATE TRIGGER online_visible_site_insert_delete
    AFTER INSERT OR DELETE ON online_media_sites
    FOR EACH ROW EXECUTE FUNCTION online_visible_site_changed();

DROP TRIGGER IF EXISTS online_visible_site_update ON online_media_sites;
CREATE TRIGGER online_visible_site_update
    AFTER UPDATE OF enabled, visible_to_users, mature, priority, created_at ON online_media_sites
    FOR EACH ROW
    WHEN (OLD.enabled IS DISTINCT FROM NEW.enabled OR OLD.visible_to_users IS DISTINCT FROM NEW.visible_to_users
        OR OLD.mature IS DISTINCT FROM NEW.mature OR OLD.priority IS DISTINCT FROM NEW.priority
        OR OLD.created_at IS DISTINCT FROM NEW.created_at)
    EXECUTE FUNCTION online_visible_site_changed();

-- 分类：只有聚合标记影响归属（整站或聚合分类的规则只比站点）；只在有规则引用时才推进。
CREATE OR REPLACE FUNCTION online_visible_category_changed() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
DECLARE
    libraries UUID[];
BEGIN
    SELECT array_agg(DISTINCT rule.library_id) INTO libraries FROM online_media_library_rules rule
     WHERE (TG_OP <> 'INSERT' AND rule.site_id = OLD.site_id AND rule.category_id = OLD.external_id)
        OR (TG_OP <> 'DELETE' AND rule.site_id = NEW.site_id AND rule.category_id = NEW.external_id);
    IF libraries IS NOT NULL THEN
        PERFORM online_visible_mark_scopes(libraries);
    END IF;
    RETURN NULL;
END $$;

DROP TRIGGER IF EXISTS online_visible_category_insert_delete ON online_media_categories;
CREATE TRIGGER online_visible_category_insert_delete
    AFTER INSERT OR DELETE ON online_media_categories
    FOR EACH ROW EXECUTE FUNCTION online_visible_category_changed();

DROP TRIGGER IF EXISTS online_visible_category_update ON online_media_categories;
CREATE TRIGGER online_visible_category_update
    AFTER UPDATE OF is_aggregate, site_id, external_id ON online_media_categories
    FOR EACH ROW
    WHEN (OLD.is_aggregate IS DISTINCT FROM NEW.is_aggregate OR OLD.site_id IS DISTINCT FROM NEW.site_id
        OR OLD.external_id IS DISTINCT FROM NEW.external_id)
    EXECUTE FUNCTION online_visible_category_changed();

-- 合并开关（online_media_merge_enabled）影响全部范围的组归并。
CREATE OR REPLACE FUNCTION online_visible_config_changed() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    IF (TG_OP = 'UPDATE' AND (OLD.key = 'online_media_merge_enabled' OR NEW.key = 'online_media_merge_enabled')
            AND (OLD.key IS DISTINCT FROM NEW.key OR OLD.value IS DISTINCT FROM NEW.value))
        OR (TG_OP = 'INSERT' AND NEW.key = 'online_media_merge_enabled')
        OR (TG_OP = 'DELETE' AND OLD.key = 'online_media_merge_enabled') THEN
        PERFORM online_visible_mark_scopes(NULL);
    END IF;
    RETURN NULL;
END $$;

DROP TRIGGER IF EXISTS online_visible_config ON system_config;
CREATE TRIGGER online_visible_config
    AFTER INSERT OR DELETE OR UPDATE ON system_config
    FOR EACH ROW EXECUTE FUNCTION online_visible_config_changed();
