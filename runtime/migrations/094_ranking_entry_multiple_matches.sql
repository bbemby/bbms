-- 094: 榜单条目支持匹配多个本地版本
--
-- matched_item_id 保留为兼容代表值；实际成员关系以本表为准。
-- candidate_item_ids 继续只保存需要管理员确认的候选，不能与确定匹配混用。

CREATE TABLE IF NOT EXISTS platform_library_entry_matches (
  library_id UUID NOT NULL,
  entry_key TEXT NOT NULL,
  item_id UUID NOT NULL REFERENCES items(id) ON DELETE CASCADE,
  match_method VARCHAR(30) NOT NULL
    CHECK (match_method IN ('manual', 'external_id', 'catalog_number')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (library_id, entry_key, item_id),
  FOREIGN KEY (library_id, entry_key)
    REFERENCES platform_library_external_entries(library_id, entry_key) ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_platform_library_entry_matches_item
  ON platform_library_entry_matches(item_id);

INSERT INTO platform_library_entry_matches (library_id, entry_key, item_id, match_method)
SELECT library_id, entry_key, matched_item_id, match_method
  FROM platform_library_external_entries
 WHERE match_status = 'matched'
   AND matched_item_id IS NOT NULL
   AND match_method IN ('manual', 'external_id', 'catalog_number')
ON CONFLICT DO NOTHING;
