-- 记录每个集群节点实际运行的 BBMS 版本，用于滚动升级期间识别版本差异。

ALTER TABLE cluster_nodes
  ADD COLUMN IF NOT EXISTS version VARCHAR(64) NOT NULL DEFAULT '';
