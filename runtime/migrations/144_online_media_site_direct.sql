-- 站点「客户端直连适配」诊断结果：随「检测」一起跑，记录裸请求探测结论与说明。
-- direct_status 取值：direct_ok / direct_signed / server_blocked / needs_headers / unknown / ''（未诊断）。
ALTER TABLE online_media_sites ADD COLUMN IF NOT EXISTS direct_status TEXT NOT NULL DEFAULT '';
ALTER TABLE online_media_sites ADD COLUMN IF NOT EXISTS direct_detail TEXT NOT NULL DEFAULT '';
