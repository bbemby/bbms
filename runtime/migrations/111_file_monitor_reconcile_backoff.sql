-- 校准连续失败的次数，用于指数退避(1→2→4…最长 60 分钟)。
-- 持续性的读盘/入库错误不能让监控库每分钟整库重扫一次。
ALTER TABLE file_monitor_reconcile ADD COLUMN IF NOT EXISTS attempts INTEGER NOT NULL DEFAULT 0;
