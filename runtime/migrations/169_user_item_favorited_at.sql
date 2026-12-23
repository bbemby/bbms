-- 本地收藏时间：网页首页「我的收藏」按收藏时间倒序，与在线收藏（online_media_favorites.created_at）交错。
--
-- user_item_data 原来没有任何时间列可用（last_played_date 随播放进度变化，不能代表收藏时间），
-- 这里新增 favorited_at，由触发器在收藏状态翻转时维护，所有写入路径（收藏接口、UserData 接口、
-- 进度上报、剧集合并）都不需要改：
--   - 收藏（插入即收藏，或 FALSE → TRUE）：记 NOW()；插入时已带值（如备份恢复）则保留。
--   - 取消收藏：清空。
--   - 收藏状态不变的更新（播放进度等）：不触发，时间保持不变。
-- 历史收藏无从得知收藏时间，保持 NULL，排序时排在有时间的收藏之后（再按名称），不做猜测性回填。

-- 加列和建触发器要在 user_item_data 上拿锁；被长事务占着时不排队，等不到就让迁移失败、重启后再试。
SET LOCAL lock_timeout = '10s';

ALTER TABLE user_item_data ADD COLUMN IF NOT EXISTS favorited_at TIMESTAMPTZ;

CREATE OR REPLACE FUNCTION user_item_data_track_favorited_at() RETURNS TRIGGER AS $$
BEGIN
    IF NOT NEW.is_favorite THEN
        NEW.favorited_at := NULL;
    ELSIF TG_OP = 'INSERT' THEN
        NEW.favorited_at := COALESCE(NEW.favorited_at, NOW());
    ELSIF NOT OLD.is_favorite THEN
        NEW.favorited_at := NOW();
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- WHEN 条件在调用函数前判断：进度上报等不改收藏状态的写入不进 plpgsql。
DROP TRIGGER IF EXISTS user_item_data_favorited_at_ins ON user_item_data;
CREATE TRIGGER user_item_data_favorited_at_ins
    BEFORE INSERT ON user_item_data
    FOR EACH ROW WHEN (NEW.is_favorite OR NEW.favorited_at IS NOT NULL)
    EXECUTE FUNCTION user_item_data_track_favorited_at();

DROP TRIGGER IF EXISTS user_item_data_favorited_at_upd ON user_item_data;
CREATE TRIGGER user_item_data_favorited_at_upd
    BEFORE UPDATE OF is_favorite ON user_item_data
    FOR EACH ROW WHEN (OLD.is_favorite IS DISTINCT FROM NEW.is_favorite)
    EXECUTE FUNCTION user_item_data_track_favorited_at();
