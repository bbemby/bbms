-- 090: 显式成员型虚拟库 E1（可用化）
--
-- 三条主线：
--   1. Presentation 通道：远端榜单条目带上海报/简介/评分/标签，只进管理后台，
--      永不回写 items，URL 不触发 BBMS 任何抓取（浏览器直连）。
--   2. Run 通道：拉取/重匹配从「同步阻塞的黑盒」变成可查询的运行记录 + 变化明细。
--   3. 自动重匹配：items.updated_at 水位轮询 + entry 身份反查表定点重算，
--      与 scanner / ingest / scrape 三个领域零耦合。

-- ① 远端条目的展示信息。只服务管理后台，用户端 DTO 走 members JOIN items，
--    结构上就不经过这张表。
ALTER TABLE platform_library_external_entries
  ADD COLUMN IF NOT EXISTS presentation JSONB NOT NULL DEFAULT '{}'::jsonb;

-- 候选理由与 candidate_item_ids 按下标对齐（unnest(a, b) 同时展开）。
-- 老数据为空数组时 unnest 会补 NULL，读取侧兜底成 'title'。
ALTER TABLE platform_library_external_entries
  ADD COLUMN IF NOT EXISTS candidate_reasons TEXT[] NOT NULL DEFAULT '{}';

-- ② 每库自动重匹配开关（决策 B2），默认开；另加结构化错误码与数据源可用性标记。
ALTER TABLE platform_library_bindings
  ADD COLUMN IF NOT EXISTS auto_rematch_enabled BOOLEAN NOT NULL DEFAULT TRUE;
ALTER TABLE platform_library_bindings
  ADD COLUMN IF NOT EXISTS last_error_code VARCHAR(64);
-- 榜单被工作台取消发布 / 从 token 白名单移除时远端返回 404 ranking.list.not_found。
-- 这不是「同步失败」，而是「数据源停止供给」：旧 Entries 与 Members 保留不清空，
-- 仅在 UI 上标注，避免管理员误以为库坏了。
ALTER TABLE platform_library_bindings
  ADD COLUMN IF NOT EXISTS source_unavailable BOOLEAN NOT NULL DEFAULT FALSE;

-- ③ Connector 级图片开关（决策 A）。远端图片走浏览器直连，网络不通时关掉退化为纯文字。
ALTER TABLE ranking_connectors
  ADD COLUMN IF NOT EXISTS presentation_images_enabled BOOLEAN NOT NULL DEFAULT TRUE;

-- ④ 同步运行记录。每库最近 100 条，超出按 started_at 淘汰。
CREATE TABLE IF NOT EXISTS platform_library_sync_runs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  library_id UUID NOT NULL REFERENCES platform_libraries(id) ON DELETE CASCADE,
  trigger VARCHAR(20) NOT NULL
    CHECK (trigger IN ('manual', 'rematch', 'rebind', 'override', 'auto_rematch', 'import')),
  status VARCHAR(20) NOT NULL
    CHECK (status IN ('running', 'succeeded', 'not_modified', 'failed')),
  phase VARCHAR(20),
  snapshot_version TEXT,
  content_hash TEXT,
  entry_count INTEGER,
  matched_before INTEGER,
  matched_after INTEGER,
  missing_before INTEGER,
  missing_after INTEGER,
  ambiguous_before INTEGER,
  ambiguous_after INTEGER,
  ignored_before INTEGER,
  ignored_after INTEGER,
  added_entry_keys TEXT[] NOT NULL DEFAULT '{}',
  removed_entry_keys TEXT[] NOT NULL DEFAULT '{}',
  added_count INTEGER NOT NULL DEFAULT 0,
  removed_count INTEGER NOT NULL DEFAULT 0,
  newly_matched_count INTEGER NOT NULL DEFAULT 0,
  newly_missing_count INTEGER NOT NULL DEFAULT 0,
  presentation_dropped_count INTEGER NOT NULL DEFAULT 0,
  error_code VARCHAR(64),
  error_message TEXT,
  duration_ms INTEGER,
  started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  finished_at TIMESTAMPTZ
);

-- 单库互斥：同一虚拟库同时只允许一个 running Run。应用层的乐观检查之外再由 DB 兜底。
CREATE UNIQUE INDEX IF NOT EXISTS uq_platform_library_sync_runs_active
  ON platform_library_sync_runs(library_id)
  WHERE status = 'running';

CREATE INDEX IF NOT EXISTS idx_platform_library_sync_runs_library
  ON platform_library_sync_runs(library_id, started_at DESC);

-- ⑤ 第四态「已忽略」。跨快照保留，与 platform_library_match_overrides 并列，
--    都是「人工判定」。优先级：override > decision(ignored) > 自动匹配结果。
CREATE TABLE IF NOT EXISTS platform_library_entry_decisions (
  library_id UUID NOT NULL REFERENCES platform_libraries(id) ON DELETE CASCADE,
  entry_key TEXT NOT NULL,
  decision VARCHAR(20) NOT NULL CHECK (decision IN ('ignored')),
  note TEXT,
  decided_by UUID REFERENCES users(id) ON DELETE SET NULL,
  decided_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (library_id, entry_key)
);

-- ⑥ 身份反查表。写 entries 的同一事务内维护，是自动重匹配「定点重算」的索引基础：
--    一个 item 的身份键变了，命中哪些 entry 是一次 btree，而不是全库重跑。
CREATE TABLE IF NOT EXISTS platform_library_entry_identities (
  library_id UUID NOT NULL REFERENCES platform_libraries(id) ON DELETE CASCADE,
  entry_key TEXT NOT NULL,
  identity_kind VARCHAR(16) NOT NULL
    CHECK (identity_kind IN ('external_id', 'catalog', 'title')),
  identity_key TEXT NOT NULL,
  PRIMARY KEY (library_id, entry_key, identity_kind, identity_key)
);

CREATE INDEX IF NOT EXISTS idx_entry_identities_key
  ON platform_library_entry_identities(identity_key);

-- ⑦ 自动重匹配 Watcher 的水位轮询依赖此索引（此前没有）。
--    items.updated_at 在 fsnotify / 扫库 / Webhook 三条事件源的身份写入路径上都被维护，
--    是这条链路唯一可靠的公共出口。
CREATE INDEX IF NOT EXISTS idx_items_updated_at ON items(updated_at);
