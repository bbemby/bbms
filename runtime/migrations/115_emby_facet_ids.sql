-- Emby NameLongIdPair 使用整数 ID；保留 genres.id UUID 和 items.studio 名称。
ALTER TABLE genres ADD COLUMN IF NOT EXISTS emby_id BIGSERIAL;
CREATE UNIQUE INDEX IF NOT EXISTS idx_genres_emby_id ON genres(emby_id);

CREATE TABLE IF NOT EXISTS studios (
    id BIGSERIAL PRIMARY KEY,
    name TEXT NOT NULL UNIQUE
);

ALTER TABLE items ADD COLUMN IF NOT EXISTS studio_id BIGINT REFERENCES studios(id);
CREATE INDEX IF NOT EXISTS idx_items_studio_id ON items(studio_id) WHERE studio_id IS NOT NULL;

INSERT INTO studios(name)
SELECT DISTINCT studio FROM items WHERE studio IS NOT NULL AND studio <> ''
ORDER BY studio
ON CONFLICT (name) DO NOTHING;

UPDATE items i SET studio_id = s.id
FROM studios s WHERE s.name = i.studio AND i.studio_id IS DISTINCT FROM s.id;

-- 所有扫描、刮削、管理及备份恢复写入口统一维护映射；列表读取无需逐条查询。
CREATE OR REPLACE FUNCTION sync_item_studio_id() RETURNS TRIGGER AS $$
BEGIN
    NEW.studio_id := NULL;
    IF NEW.studio IS NOT NULL AND NEW.studio <> '' THEN
        SELECT id INTO NEW.studio_id FROM studios WHERE name = NEW.studio;
        IF NEW.studio_id IS NULL THEN
            INSERT INTO studios(name) VALUES (NEW.studio)
            ON CONFLICT (name) DO UPDATE SET name = EXCLUDED.name
            RETURNING id INTO NEW.studio_id;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS items_sync_studio_id ON items;
CREATE TRIGGER items_sync_studio_id
BEFORE INSERT OR UPDATE OF studio, studio_id ON items
FOR EACH ROW EXECUTE FUNCTION sync_item_studio_id();
