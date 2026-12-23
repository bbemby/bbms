-- 在线入库通知改为「只有后台同步发现的内容才通知，每条只判定一次」。
-- 升级前积压的未通知行混着浏览/搜索/详情顺带写入的旧内容、等待归库补发的片目，
-- 按新规则重新判定会把它们当新内容推出去：全部记为已通知（只打标记、不发事件），
-- 升级后的第一次同步起按新规则推送。
UPDATE online_media_titles SET library_new_notified_at = NOW() WHERE library_new_notified_at IS NULL;
UPDATE online_media_playables SET library_new_notified_at = NOW() WHERE library_new_notified_at IS NULL;
