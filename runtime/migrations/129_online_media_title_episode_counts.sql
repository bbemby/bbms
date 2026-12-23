ALTER TABLE online_media_titles
  ADD COLUMN IF NOT EXISTS episode_count INTEGER,
  ADD COLUMN IF NOT EXISTS season_count INTEGER;

WITH known_counts AS (
    SELECT title_id, count(*) AS episodes,
           count(DISTINCT COALESCE(substring(episode_key FROM '^s([0-9]{1,3})e[0-9]{1,4}$')::integer, 1)) AS seasons
      FROM online_media_playables
     WHERE episode_key <> 'movie'
     GROUP BY title_id
)
UPDATE online_media_titles title
   SET episode_count = known.episodes, season_count = known.seasons
  FROM known_counts known
 WHERE title.id = known.title_id AND title.kind = 'series' AND title.episode_count IS NULL;
