-- 物理媒体库的用户端可见性。关闭后仍保留扫描、监控和后台管理能力。
ALTER TABLE libraries
    ADD COLUMN IF NOT EXISTS is_visible_to_users BOOLEAN NOT NULL DEFAULT TRUE;
