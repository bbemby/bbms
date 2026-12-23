-- 统一搜索（第 1 步）：搜索文档表、2-gram 函数、脏键触发器。
--
-- search_docs 一行是一个可被搜到的条目：本地条目（电影 / 剧集 / 单集）或在线片目（每个片目一行，
-- 合并组成员各一行，按 hit_key 去重）。与用户无关，权限与在线可见性在读时过滤。
-- 2-gram GIN 索引不在迁移里建（迁移在事务里，不能 CONCURRENTLY）：由后台在回填完成后
-- CREATE INDEX CONCURRENTLY（见 internal/search/index.go）。
--
-- 开关 system_config.search_index = off（缺省）/ maintain / shadow / read。off 时触发器不记脏键
-- （search_index_state.enabled = FALSE），对入库只多一次单行读取。

-- 建触发器要在 items / media_versions / online_media_titles 上拿锁。有长查询占着表时不要排队
-- （排队会堵住之后所有读写），等不到就让迁移失败、服务重启后再试。
SET LOCAL lock_timeout = '10s';

CREATE TABLE IF NOT EXISTS search_docs (
    doc_key    UUID        PRIMARY KEY,           -- 本地：items.id；在线：online_media_titles.id
    source     TEXT        NOT NULL,              -- local / online
    kind       TEXT        NOT NULL,              -- movie / series / episode
    hit_key    UUID        NOT NULL,              -- 去重键：本地电影 COALESCE(merged_to_id, id)；在线 COALESCE(group_id, id)
    library_id UUID,                              -- 本地物理库（权限过滤）
    site_id    UUID,                              -- 在线站点（成员级可见性）
    name_norm  TEXT        NOT NULL DEFAULT '',
    orig_norm  TEXT        NOT NULL DEFAULT '',   -- 原名（与标题相同时为空）
    code_norm  TEXT        NOT NULL DEFAULT '',   -- 番号
    ver_norm   TEXT        NOT NULL DEFAULT '',   -- 版本名，多个之间用 chr(31) 分隔
    sort_key   TEXT        NOT NULL DEFAULT '',
    year       INTEGER,
    created_at TIMESTAMPTZ,
    premiere   DATE,
    rating     NUMERIC,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS search_dirty_keys (
    doc_key   UUID        PRIMARY KEY,
    source    TEXT        NOT NULL,
    queued_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 单行状态：enabled 控制触发器是否记脏键；回填游标与完成标记；drained_at 是最近一次排空脏键的时间。
CREATE TABLE IF NOT EXISTS search_index_state (
    id              BOOLEAN     PRIMARY KEY DEFAULT TRUE CHECK (id),
    enabled         BOOLEAN     NOT NULL DEFAULT FALSE,
    local_cursor    UUID,
    online_cursor   UUID,
    backfill_done   BOOLEAN     NOT NULL DEFAULT FALSE,
    backfill_at     TIMESTAMPTZ,
    drained_at      TIMESTAMPTZ
);
INSERT INTO search_index_state (id) VALUES (TRUE) ON CONFLICT DO NOTHING;

-- 影子对照（第 3 步）：抽样记录旧路径与统一搜索的结果差异，保留 14 天。
CREATE TABLE IF NOT EXISTS search_shadow_samples (
    id          BIGSERIAL   PRIMARY KEY,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    endpoint    TEXT        NOT NULL,
    client      TEXT        NOT NULL DEFAULT '',
    term_len    INTEGER     NOT NULL,
    sort_by     TEXT        NOT NULL DEFAULT '',
    detail      JSONB       NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_search_shadow_samples_created ON search_shadow_samples (created_at);

-- 规范化：NFKC（全角转半角等）后小写。读写两侧都用它，保证一致。
CREATE OR REPLACE FUNCTION search_norm(t TEXT) RETURNS TEXT
LANGUAGE sql IMMUTABLE PARALLEL SAFE AS $$
    SELECT COALESCE(lower(normalize(t, NFKC)), '')
$$;

-- 相邻两个字一组，去重；跨 chr(31) 分隔符与含空白的组合不要。
CREATE OR REPLACE FUNCTION search_bigrams(t TEXT) RETURNS TEXT[]
LANGUAGE sql IMMUTABLE PARALLEL SAFE STRICT AS $$
    SELECT COALESCE(array_agg(DISTINCT g), '{}') FROM (
        SELECT substr(t, i, 2) AS g FROM generate_series(1, char_length(t) - 1) AS i
    ) grams
    WHERE position(chr(31) IN g) = 0 AND g !~ '\s'
$$;

CREATE OR REPLACE FUNCTION search_queue_key(key UUID, src TEXT) RETURNS VOID
LANGUAGE plpgsql AS $$
BEGIN
    IF key IS NULL OR NOT COALESCE((SELECT enabled FROM search_index_state), FALSE) THEN
        RETURN;
    END IF;
    INSERT INTO search_dirty_keys (doc_key, source) VALUES (key, src) ON CONFLICT DO NOTHING;
END;
$$;

-- 条目：自身变化；文件路径出现或消失时，同路径版本所在的条目也要重算（借用版本规则依赖别的条目）。
CREATE OR REPLACE FUNCTION search_item_changed() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    IF NOT COALESCE((SELECT enabled FROM search_index_state), FALSE) THEN
        RETURN NULL;
    END IF;
    IF TG_OP <> 'INSERT' THEN
        PERFORM search_queue_key(OLD.id, 'local');
        IF OLD.file_path IS NOT NULL AND (TG_OP = 'DELETE' OR OLD.file_path IS DISTINCT FROM NEW.file_path) THEN
            INSERT INTO search_dirty_keys (doc_key, source)
            SELECT mv.item_id, 'local' FROM media_versions mv
             WHERE mv.file_path COLLATE "C" = OLD.file_path AND NOT mv.is_primary
            ON CONFLICT DO NOTHING;
        END IF;
    END IF;
    IF TG_OP <> 'DELETE' THEN
        PERFORM search_queue_key(NEW.id, 'local');
        IF NEW.file_path IS NOT NULL AND (TG_OP = 'INSERT' OR OLD.file_path IS DISTINCT FROM NEW.file_path) THEN
            INSERT INTO search_dirty_keys (doc_key, source)
            SELECT mv.item_id, 'local' FROM media_versions mv
             WHERE mv.file_path COLLATE "C" = NEW.file_path AND NOT mv.is_primary
            ON CONFLICT DO NOTHING;
        END IF;
    END IF;
    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS search_items_insert_delete ON items;
CREATE TRIGGER search_items_insert_delete
    AFTER INSERT OR DELETE ON items
    FOR EACH ROW EXECUTE FUNCTION search_item_changed();

DROP TRIGGER IF EXISTS search_items_update ON items;
CREATE TRIGGER search_items_update
    AFTER UPDATE OF name, original_title, catalog_number, sort_name, type, library_id, merged_to_id,
        production_year, premiere_date, community_rating, created_at, file_path ON items
    FOR EACH ROW
    WHEN (OLD.name IS DISTINCT FROM NEW.name OR OLD.original_title IS DISTINCT FROM NEW.original_title
        OR OLD.catalog_number IS DISTINCT FROM NEW.catalog_number OR OLD.sort_name IS DISTINCT FROM NEW.sort_name
        OR OLD.type IS DISTINCT FROM NEW.type OR OLD.library_id IS DISTINCT FROM NEW.library_id
        OR OLD.merged_to_id IS DISTINCT FROM NEW.merged_to_id OR OLD.production_year IS DISTINCT FROM NEW.production_year
        OR OLD.premiere_date IS DISTINCT FROM NEW.premiere_date OR OLD.community_rating IS DISTINCT FROM NEW.community_rating
        OR OLD.created_at IS DISTINCT FROM NEW.created_at OR OLD.file_path IS DISTINCT FROM NEW.file_path)
    EXECUTE FUNCTION search_item_changed();

CREATE OR REPLACE FUNCTION search_version_changed() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP <> 'INSERT' THEN
        PERFORM search_queue_key(OLD.item_id, 'local');
    END IF;
    IF TG_OP <> 'DELETE' THEN
        PERFORM search_queue_key(NEW.item_id, 'local');
    END IF;
    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS search_versions_insert_delete ON media_versions;
CREATE TRIGGER search_versions_insert_delete
    AFTER INSERT OR DELETE ON media_versions
    FOR EACH ROW EXECUTE FUNCTION search_version_changed();

DROP TRIGGER IF EXISTS search_versions_update ON media_versions;
CREATE TRIGGER search_versions_update
    AFTER UPDATE OF name, file_path, item_id ON media_versions
    FOR EACH ROW
    WHEN (OLD.name IS DISTINCT FROM NEW.name OR OLD.file_path IS DISTINCT FROM NEW.file_path
        OR OLD.item_id IS DISTINCT FROM NEW.item_id)
    EXECUTE FUNCTION search_version_changed();

CREATE OR REPLACE FUNCTION search_online_title_changed() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP <> 'INSERT' THEN
        PERFORM search_queue_key(OLD.id, 'online');
    END IF;
    IF TG_OP <> 'DELETE' THEN
        PERFORM search_queue_key(NEW.id, 'online');
    END IF;
    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS search_online_titles_insert_delete ON online_media_titles;
CREATE TRIGGER search_online_titles_insert_delete
    AFTER INSERT OR DELETE ON online_media_titles
    FOR EACH ROW EXECUTE FUNCTION search_online_title_changed();

DROP TRIGGER IF EXISTS search_online_titles_update ON online_media_titles;
CREATE TRIGGER search_online_titles_update
    AFTER UPDATE OF name, code, kind, site_id, group_id, unavailable_since, year, first_seen_at, release_date, rating
    ON online_media_titles
    FOR EACH ROW
    WHEN (OLD.name IS DISTINCT FROM NEW.name OR OLD.code IS DISTINCT FROM NEW.code OR OLD.kind IS DISTINCT FROM NEW.kind
        OR OLD.site_id IS DISTINCT FROM NEW.site_id OR OLD.group_id IS DISTINCT FROM NEW.group_id
        OR OLD.unavailable_since IS DISTINCT FROM NEW.unavailable_since OR OLD.year IS DISTINCT FROM NEW.year
        OR OLD.first_seen_at IS DISTINCT FROM NEW.first_seen_at OR OLD.release_date IS DISTINCT FROM NEW.release_date
        OR OLD.rating IS DISTINCT FROM NEW.rating)
    EXECUTE FUNCTION search_online_title_changed();
