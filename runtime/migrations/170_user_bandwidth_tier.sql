-- BBMS 专用带宽等级：bbms 只存储并在 /Users/Me、/Users/{id} 顶层输出 BbmsBandwidthTier，
-- 不在 bbms 内限速；限速由网关按等级执行。与 Emby 的 RemoteClientBitrateLimit（媒体码率上限）无关。
ALTER TABLE user_policies ADD COLUMN IF NOT EXISTS bbms_bandwidth_tier TEXT NOT NULL DEFAULT 'normal';

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'user_policies_bbms_bandwidth_tier_check'
    ) THEN
        ALTER TABLE user_policies ADD CONSTRAINT user_policies_bbms_bandwidth_tier_check
            CHECK (bbms_bandwidth_tier IN ('normal', 'whitelist', 'unlimited'));
    END IF;
END $$;
