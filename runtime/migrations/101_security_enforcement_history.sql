ALTER TABLE users ADD COLUMN IF NOT EXISTS security_revision BIGINT NOT NULL DEFAULT 0;
-- Accounts disabled before this upgrade must not regain their old credentials
-- when an administrator enables them later.
UPDATE users SET security_revision = security_revision + 1 WHERE is_disabled;
DELETE FROM access_tokens t USING users u WHERE t.user_id=u.id AND u.is_disabled;

CREATE TABLE IF NOT EXISTS account_security_events (
    id BIGSERIAL PRIMARY KEY,
    user_id UUID NOT NULL,
    user_name TEXT NOT NULL,
    action TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_account_security_events_user_time ON account_security_events(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_account_security_events_time ON account_security_events(created_at DESC);
INSERT INTO account_security_events(user_id, user_name, action)
SELECT id, name, 'disabled_snapshot' FROM users WHERE is_disabled;

CREATE TABLE IF NOT EXISTS media_access_block_history (
    id BIGSERIAL PRIMARY KEY,
    block_id BIGINT NOT NULL,
    scope_type TEXT NOT NULL,
    scope_value TEXT NOT NULL,
    reason TEXT NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ NOT NULL,
    expires_at TIMESTAMPTZ,
    released_at TIMESTAMPTZ,
    release_reason TEXT NOT NULL DEFAULT ''
);
CREATE INDEX IF NOT EXISTS idx_media_block_history_time ON media_access_block_history(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_media_block_history_scope ON media_access_block_history(scope_type, scope_value, created_at DESC);
INSERT INTO media_access_block_history(block_id, scope_type, scope_value, reason, created_at, expires_at)
SELECT id, scope_type, scope_value, reason, created_at, expires_at FROM media_access_blocks;

CREATE OR REPLACE FUNCTION audit_media_access_block() RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        UPDATE media_access_block_history SET released_at=NOW(),
            release_reason=CASE WHEN TG_OP='DELETE' THEN 'manual_release' ELSE 'replaced' END
        WHERE block_id=OLD.id AND released_at IS NULL AND (expires_at IS NULL OR expires_at>NOW());
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        INSERT INTO media_access_block_history(block_id, scope_type, scope_value, reason, created_at, expires_at)
        VALUES(NEW.id, NEW.scope_type, NEW.scope_value, NEW.reason, NEW.created_at, NEW.expires_at);
        RETURN NEW;
    END IF;
    RETURN OLD;
END;
$$ LANGUAGE plpgsql;
DROP TRIGGER IF EXISTS media_access_block_audit ON media_access_blocks;
CREATE TRIGGER media_access_block_audit AFTER INSERT OR UPDATE OR DELETE ON media_access_blocks
FOR EACH ROW EXECUTE FUNCTION audit_media_access_block();
