-- 清理在线片目简介里的 HTML。
-- CMS 采集接口的 vod_content 常是转义过的 HTML（&lt;p&gt;…），旧解析只反转义一次，
-- 客户端会直接显示 <p> 等标签。解析侧已改为输出纯文本（cms_summary.go），这里清理存量：
-- 反转义常见实体 → 去标签 → 折叠空白。推进 updated_at，让 Emby 客户端按 DateModified 重新拉取简介。
UPDATE online_media_titles
SET summary = btrim(regexp_replace(regexp_replace(
        replace(replace(replace(replace(replace(replace(summary,
          '&amp;', '&'), '&lt;', '<'), '&gt;', '>'), '&quot;', '"'), '&nbsp;', ' '), '&#39;', ''''),
        '<[^>]*>', ' ', 'g'),
      '\s+', ' ', 'g')),
    updated_at = NOW()
WHERE summary ~ '<[a-zA-Z/!][^>]*>' OR summary ~ '&(lt|gt|amp|nbsp|quot|#39);';
