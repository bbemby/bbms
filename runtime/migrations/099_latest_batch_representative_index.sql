-- LatestBatch 按物理库批量选择电影多版本代表项时的排序索引。
-- 排序顺序与 item_read_repository.latestItemsBatchQuery 保持一致。
CREATE INDEX IF NOT EXISTS idx_items_latest_batch_movie_representative
  ON items (
    library_id,
    (COALESCE(merged_to_id, id)),
    (CASE WHEN merged_to_id IS NULL THEN 0 ELSE 1 END),
    (CASE WHEN primary_image_tag IS NOT NULL THEN 0 ELSE 1 END),
    (CASE WHEN primary_image_path IS NOT NULL AND primary_image_path <> '' THEN 0 ELSE 1 END),
    (CASE WHEN overview IS NOT NULL AND overview <> '' THEN 0 ELSE 1 END),
    created_at DESC,
    id
  )
  WHERE type = 'Movie';
