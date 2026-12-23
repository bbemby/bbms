-- REST 密钥的访问类型。admin 是原来的行为（完整管理员），已有密钥全部落在默认值上，行为不变；
-- readonly 只能读取，允许的范围见 internal/httpapi/middleware/api_key_access.go。
-- 只对 REST 生效，MCP 密钥仍由 is_mcp 和 scopes 决定。
--
-- 171 之前的镜像不认识这一列，会把只读密钥当成管理员：回退前先删掉全部只读密钥。
ALTER TABLE api_keys ADD COLUMN IF NOT EXISTS access TEXT NOT NULL DEFAULT 'admin';

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'api_keys_access_check'
    ) THEN
        ALTER TABLE api_keys ADD CONSTRAINT api_keys_access_check
            CHECK (access IN ('admin', 'readonly'));
    END IF;
END $$;
