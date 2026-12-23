-- Repair legacy TV hierarchies where a mixed-library Folder already owned the
-- season path before the TV scanner attempted to create a Season. Preserve the
-- Folder UUID so existing Episode foreign keys and client item IDs stay stable.

WITH folder_candidates AS (
  SELECT folder.id AS folder_id,
         series.id AS series_id,
         series.name AS series_name,
         COALESCE((
           SELECT MAX(existing.index_number)
             FROM items existing
            WHERE existing.parent_id = series.id
              AND existing.type = 'Season'
         ), 0) + ROW_NUMBER() OVER (
           PARTITION BY series.id
           ORDER BY COALESCE(folder.sort_name, folder.name), folder.id
         ) AS season_index
    FROM items folder
    JOIN items series ON series.id = folder.parent_id AND series.type = 'Series'
   WHERE folder.type = 'Folder'
     AND EXISTS (
       SELECT 1
         FROM items episode
        WHERE episode.type = 'Episode'
          AND (episode.parent_id = folder.id OR episode.season_id = folder.id)
     )
)
UPDATE items episode
   SET parent_id = candidate.folder_id,
       season_id = candidate.folder_id,
       series_id = candidate.series_id,
       series_name = candidate.series_name,
       parent_index_number = candidate.season_index::integer,
       updated_at = NOW()
  FROM folder_candidates candidate
 WHERE episode.type = 'Episode'
   AND (episode.parent_id = candidate.folder_id OR episode.season_id = candidate.folder_id);

WITH folder_candidates AS (
  SELECT folder.id AS folder_id,
         series.id AS series_id,
         series.name AS series_name,
         COALESCE((
           SELECT MAX(existing.index_number)
             FROM items existing
            WHERE existing.parent_id = series.id
              AND existing.type = 'Season'
         ), 0) + ROW_NUMBER() OVER (
           PARTITION BY series.id
           ORDER BY COALESCE(folder.sort_name, folder.name), folder.id
         ) AS season_index
    FROM items folder
    JOIN items series ON series.id = folder.parent_id AND series.type = 'Series'
   WHERE folder.type = 'Folder'
     AND EXISTS (
       SELECT 1
         FROM items episode
        WHERE episode.type = 'Episode'
          AND (episode.parent_id = folder.id OR episode.season_id = folder.id)
     )
)
UPDATE items folder
   SET type = 'Season',
       index_number = candidate.season_index::integer,
       series_id = candidate.series_id,
       series_name = candidate.series_name,
       updated_at = NOW()
  FROM folder_candidates candidate
 WHERE folder.id = candidate.folder_id
   AND folder.type = 'Folder';
