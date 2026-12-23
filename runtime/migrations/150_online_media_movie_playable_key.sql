-- 电影主播放项键统一为 'movie'。
-- rule / corepress / maccms-html 引擎曾把电影的唯一播放项记为 'e1'，而 Emby 投影、进度、排序、
-- 入库通知等 SQL 都以 episode_key = 'movie' 识别电影主播放项，导致这些电影在 Emby 客户端无法播放。
-- 适配器已改为生成 'movie'；这里把存量的「电影唯一 e1 播放项」原地改名：
-- 行 id / emby_id 不变，观看进度、播放记录、入库通知标记随之保留。
UPDATE online_media_playables playable
SET episode_key = 'movie', updated_at = NOW()
FROM online_media_titles title
WHERE playable.title_id = title.id
  AND title.kind = 'movie'
  AND playable.episode_key = 'e1'
  AND NOT EXISTS (
    SELECT 1 FROM online_media_playables other
    WHERE other.title_id = playable.title_id AND other.id <> playable.id
  );
