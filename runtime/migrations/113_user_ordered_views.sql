-- Emby 用户级媒体库展示顺序；空数组表示沿用管理员的全局默认顺序。
ALTER TABLE users
    ADD COLUMN IF NOT EXISTS ordered_views TEXT[] NOT NULL DEFAULT '{}';
