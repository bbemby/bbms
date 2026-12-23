-- 订阅站点的名字锁定：管理员在后台改过订阅站点的名字后，订阅刷新保留本地名字，不再用 feed 名覆盖
-- （与 mature、client_direct 的本地值处理一致）。管理端可清除锁定，恢复跟随订阅。
-- 带常量默认值的 ADD COLUMN 只改目录、不重写表，持锁时间很短。
-- 回滚：旧版本程序按显式列名读写，不受多出的列影响，可直接换回旧镜像；如需删除列：
--   ALTER TABLE online_media_sites DROP COLUMN IF EXISTS name_locked;
--   DELETE FROM migrations WHERE name = '162_online_media_sites_name_locked.sql';
ALTER TABLE online_media_sites ADD COLUMN IF NOT EXISTS name_locked BOOLEAN NOT NULL DEFAULT FALSE;
