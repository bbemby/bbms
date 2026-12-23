-- MCP 接入的权限分级。
--
-- 背景：middleware/auth.go 里任何 api_key 解析出来都是 IsAdmin=true，没有任何能力边界。
-- 把这样一把 key 交给会自主决策的 AI，等于交出完整管理员权限（含删除磁盘文件），
-- 而 prompt injection（例如影片简介里藏指令）是真实攻击面。
--
-- 向后兼容：既有 key 的 scopes 为空数组、is_mcp=false，在 REST 路径上行为完全不变
-- （仍按 admin 放行），现有 Emby 客户端与脚本不受影响；scopes 只在 /mcp 入口强制生效。
ALTER TABLE api_keys ADD COLUMN IF NOT EXISTS scopes TEXT[] NOT NULL DEFAULT '{}';
ALTER TABLE api_keys ADD COLUMN IF NOT EXISTS is_mcp BOOLEAN NOT NULL DEFAULT FALSE;

-- MCP key 数量远少于普通 key，用部分索引。
CREATE INDEX IF NOT EXISTS idx_api_keys_is_mcp ON api_keys(is_mcp) WHERE is_mcp;
