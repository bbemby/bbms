-- 096: 榜单本地匹配的强身份、标题和可播放判定索引。
-- 表达式必须与 repository 查询保持一致，避免首次历史收敛逐库顺序扫描 items。

CREATE INDEX IF NOT EXISTS idx_items_catalog_number_normalized
  ON items ((translate(
    BTRIM(COALESCE(catalog_number, '')),
    'abcdefghijklmnopqrstuvwxyz -_',
    'ABCDEFGHIJKLMNOPQRSTUVWXYZ'
  )));

CREATE INDEX IF NOT EXISTS idx_items_ranking_name_normalized
  ON items ((lower(BTRIM(name))))
  WHERE type IN ('Movie', 'Series') AND merged_to_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_items_ranking_original_title_normalized
  ON items ((lower(BTRIM(original_title))))
  WHERE type IN ('Movie', 'Series') AND merged_to_id IS NULL AND original_title IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_items_canonical_id
  ON items ((COALESCE(merged_to_id, id)));

CREATE INDEX IF NOT EXISTS idx_items_episode_series_id
  ON items (series_id)
  WHERE type = 'Episode' AND series_id IS NOT NULL;
