UPDATE source_providers
   SET enabled = FALSE,
       searchable = FALSE,
       health_status = 'retired',
       last_error = 'CSP/JAR 站点已退役，请使用 CMS 接口',
       capabilities = capabilities - 'health',
       updated_at = NOW()
 WHERE runtime_kind = 'csp_dex';

UPDATE source_refresh_queue AS task
   SET status = 'failed', last_error = 'CSP/JAR 站点已退役，请使用 CMS 接口', updated_at = NOW()
 WHERE task.status IN ('pending', 'running')
   AND EXISTS (
     SELECT 1 FROM source_providers AS provider
      WHERE provider.runtime_kind = 'csp_dex'
        AND (
          (task.target_kind = 'provider' AND task.target_id = provider.id)
          OR (task.target_kind = 'item' AND EXISTS (
            SELECT 1 FROM source_items AS item WHERE item.id = task.target_id AND item.provider_id = provider.id
          ))
        )
   );
