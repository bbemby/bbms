-- MCP 操作审计。
--
-- media_access_events(083) 只审计媒体访问（播放/拉流），管理类写操作此前没有任何留痕。
-- AI 会自主决策调用哪个工具，"它做了什么、为什么做"必须可事后追溯，否则出问题无从查起。
CREATE TABLE IF NOT EXISTS mcp_audit_events (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  api_key_id    UUID REFERENCES api_keys(id) ON DELETE SET NULL,
  api_key_name  TEXT NOT NULL DEFAULT '',
  client_name   TEXT NOT NULL DEFAULT '',
  client_ip     TEXT NOT NULL DEFAULT '',
  -- JSON-RPC 方法名（initialize / tools/list / tools/call）
  method        TEXT NOT NULL DEFAULT '',
  tool_name     TEXT NOT NULL DEFAULT '',
  arguments     JSONB,
  -- allowed / denied_scope / denied_auth / proposed / executed / error
  decision      TEXT NOT NULL DEFAULT '',
  reason        TEXT NOT NULL DEFAULT '',
  result_summary TEXT NOT NULL DEFAULT '',
  proposal_id   UUID,
  latency_ms    INTEGER NOT NULL DEFAULT 0
);

CREATE INDEX IF NOT EXISTS idx_mcp_audit_created_at ON mcp_audit_events(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_mcp_audit_tool ON mcp_audit_events(tool_name, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_mcp_audit_decision ON mcp_audit_events(decision, created_at DESC);
