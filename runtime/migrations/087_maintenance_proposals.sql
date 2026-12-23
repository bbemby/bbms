-- AI 维护提案：AI 只能"提议"，执行必须由人在 Web UI 里逐项批准。
--
-- 为什么确认锚点必须在 UI 而不在对话里：如果只做"二次调用带 token 才执行"，AI 完全可以
-- 自己连续调两次——它没有恶意，但会"帮你省事"。把确认放在 Web UI，AI 在物理上无法代替
-- 人点那一下。删除文件不可逆（ExecuteItemDeletePlan 直接 os.Remove，无回收站），
-- 这一层护栏是"自动去重"能安全落地的前提。
CREATE TABLE IF NOT EXISTS maintenance_proposals (
  id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  -- 提案过期后不可执行：文件可能已被扫描/其他流程动过，陈旧计划直接执行是危险的。
  expires_at     TIMESTAMPTZ NOT NULL,
  kind           TEXT NOT NULL,
  -- pending / approved / rejected / executed / expired / failed
  status         TEXT NOT NULL DEFAULT 'pending',
  title          TEXT NOT NULL DEFAULT '',
  summary        TEXT NOT NULL DEFAULT '',
  created_by_key UUID REFERENCES api_keys(id) ON DELETE SET NULL,
  created_by_name TEXT NOT NULL DEFAULT '',
  reviewed_at    TIMESTAMPTZ,
  reviewed_by    UUID REFERENCES users(id) ON DELETE SET NULL,
  executed_at    TIMESTAMPTZ,
  -- 预估可释放空间与涉及条目数，供审批页一眼看清影响面。
  reclaimable_bytes BIGINT NOT NULL DEFAULT 0,
  item_count     INTEGER NOT NULL DEFAULT 0
);

CREATE INDEX IF NOT EXISTS idx_maintenance_proposals_status
  ON maintenance_proposals(status, created_at DESC);

CREATE TABLE IF NOT EXISTS maintenance_proposal_items (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  proposal_id   UUID NOT NULL REFERENCES maintenance_proposals(id) ON DELETE CASCADE,
  -- 同一组重复文件共享 group_key，UI 按组展示"保留哪个/删哪个"。
  group_key     TEXT NOT NULL DEFAULT '',
  -- exact / high / medium / low，对应 services/dedup.go 的分层判定
  confidence    TEXT NOT NULL DEFAULT 'low',
  -- delete_version / keep / merge
  action        TEXT NOT NULL,
  item_id       UUID,
  media_version_id UUID,
  file_path     TEXT NOT NULL DEFAULT '',
  file_size     BIGINT NOT NULL DEFAULT 0,
  display_name  TEXT NOT NULL DEFAULT '',
  -- 判定证据（hash 前缀、时长、编码、体积差异…），让人能一眼复核 AI 的理由。
  evidence      JSONB,
  approved      BOOLEAN NOT NULL DEFAULT FALSE,
  executed      BOOLEAN NOT NULL DEFAULT FALSE,
  execute_error TEXT NOT NULL DEFAULT ''
);

CREATE INDEX IF NOT EXISTS idx_maintenance_proposal_items_proposal
  ON maintenance_proposal_items(proposal_id);
