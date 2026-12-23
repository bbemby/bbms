ALTER TABLE online_media_playables
  ADD COLUMN IF NOT EXISTS season_number INTEGER,
  ADD COLUMN IF NOT EXISTS episode_number INTEGER,
  ADD COLUMN IF NOT EXISTS runtime_ticks BIGINT;

WITH coordinates AS (
    SELECT id, title_id, episode_key,
           COALESCE(substring(episode_key FROM '^s([0-9]{1,3})e[0-9]{1,4}$')::integer, 1) AS season,
           substring(episode_key FROM '^(?:s[0-9]{1,3})?e([0-9]{1,4})$')::integer AS episode
      FROM online_media_playables
     WHERE episode_key <> 'movie'
), numbered AS (
    SELECT id, season, COALESCE(episode,
        COALESCE(max(episode) OVER (PARTITION BY title_id, season), 0) +
        count(*) FILTER (WHERE episode IS NULL) OVER (PARTITION BY title_id, season ORDER BY episode_key, id)
    ) AS episode
    FROM coordinates
)
UPDATE online_media_playables playable
   SET season_number = numbered.season, episode_number = numbered.episode
  FROM numbered
 WHERE playable.id = numbered.id AND playable.episode_number IS NULL;
