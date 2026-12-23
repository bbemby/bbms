INSERT INTO online_media_titles (id, site_id, external_id, name, kind, year)
SELECT DISTINCT ON (site.id, item.source_item_id)
       item.public_uuid, site.id, item.source_item_id, item.title,
       CASE WHEN item.item_type = 'Movie' THEN 'movie' ELSE 'series' END, item.year
  FROM source_items item
  JOIN source_providers provider ON provider.id = item.provider_id
  JOIN online_media_sites site ON site.endpoint = btrim(provider.api)
 WHERE provider.provider_kind = 'cms_vod' AND provider.runtime_kind = 'native_cms'
   AND item.item_type IN ('Movie', 'Series')
   AND EXISTS (
     SELECT 1 FROM source_user_item_data data
      WHERE data.source_item_id = item.id
        AND (data.is_favorite OR (item.item_type = 'Movie' AND (data.played OR data.playback_position_ticks > 0)))
   )
 ORDER BY site.id, item.source_item_id, item.updated_at DESC, item.id DESC
 ON CONFLICT (site_id, external_id) DO NOTHING;

INSERT INTO online_media_favorites (user_id, title_id, created_at)
SELECT data.user_id, title.id, MAX(data.updated_at)
  FROM source_user_item_data data
  JOIN source_items item ON item.id = data.source_item_id
  JOIN online_media_titles title ON title.id = item.public_uuid
 WHERE data.is_favorite
 GROUP BY data.user_id, title.id
 ON CONFLICT (user_id, title_id) DO NOTHING;

INSERT INTO online_media_playables (title_id, episode_key, name)
SELECT title.id, 'movie', '正片'
  FROM online_media_titles title
  JOIN source_items item ON item.public_uuid = title.id
 WHERE title.kind = 'movie' AND item.item_type = 'Movie'
   AND EXISTS (
     SELECT 1 FROM source_user_item_data data
      WHERE data.source_item_id = item.id AND (data.played OR data.playback_position_ticks > 0)
   )
 ON CONFLICT (title_id, episode_key) DO NOTHING;

INSERT INTO online_media_progress (user_id, playable_id, position_ms, completed, updated_at)
SELECT data.user_id, playable.id, GREATEST(0, data.playback_position_ticks / 10000), data.played, data.updated_at
  FROM source_user_item_data data
  JOIN source_items item ON item.id = data.source_item_id
  JOIN online_media_playables playable ON playable.title_id = item.public_uuid AND playable.episode_key = 'movie'
 WHERE item.item_type = 'Movie' AND (data.played OR data.playback_position_ticks > 0)
 ON CONFLICT (user_id, playable_id) DO NOTHING;
