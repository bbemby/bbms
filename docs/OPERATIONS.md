# 运维手册

## 启动与停止

```bash
docker compose up -d
docker compose stop
docker compose logs -f --tail 100 bbms
```

主节点在 PostgreSQL 中持有 advisory lock，确保同一数据库只有一个 `primary` 实例；迁移在启动阶段执行，失败会阻止服务启动并把记录写进 `migrations` 表。`edge` 节点跳过迁移，仅承担前台访问与播放代理，后台任务通过主节点协同。

## 日志与指标

- 容器标准输出/文件日志：`/app/data/logs/`，级别由 `BBMS_CONSOLE_LOG_LEVEL`/`BBMS_FILE_LOG_LEVEL` 控制。
- 系统指标：`GET /System/Metrics` 及 SSE 流 `/System/Metrics/stream`（管理端“监控”页面）。
- 运行状态：`GET /System/Info`、`GET /System/Info/Public`、`GET /System/Ping`（无需鉴权）。
- 慢 SQL：设置 `BBMS_SQL_SLOW_MS` 后写入日志。
- 调试：`BBMS_PPROF_ADDR=127.0.0.1:6060` 时启用 net/http/pprof（默认关闭）。

## 在线源与刮削

- 在线源在管理端“在线影视”中配置：站点地址、规则、启用状态、同步间隔和分类页数。同步任务在后台队列执行，管理端可看 `sync/runs`、线路健康 `line-health` 与流量统计。
- 线路健康检查失败的线路会自动降权；可在站点诊断页查看各镜像可用性并重置健康计数。
- 元数据刮削默认使用内置 TV/电影数据源与豆瓣/Bangumi 等；可在设置中配置代理与 API Key。刮削队列支持失败重试与并发控制。
- 扫描与入库过滤规则：`/Library/IngestFilter/Rules` 可配置排除规则，扫描前后自动应用；CloudDrive 可通过 webhook（`/Library/Webhook/CloudDrive`，需要 `x-webhook-secret` 头）触发刷新。

## 媒体库维护

| 功能 | 入口 |
| --- | --- |
| 扫描所有库 | 管理端“媒体库/扫描”；API `POST /Library/Refresh` |
| 监控文件变化并刷新 | `POST /Library/Monitoring/Reload`，状态 `GET /Library/Monitoring/Status` |
| 重复文件检测 | 后台/前端“工具”页面，或 MCP `find_duplicates` |
| 清理孤儿文件/断链 | MCP `find_orphan_files` 或维护页面（需管理员确认） |
| 重算多版本合并 | `POST /Library/MergeVersions` |
| 生成封面合集 | `POST /Library/CoverArt/GenerateAll` |
| 备份 | `GET /System/Backups`、导出/恢复接口；后台“备份”页面 |
| 版本更新 | `GET /System/Update/Status`，提案接受/拒绝接口 |

## 备份与恢复

- 后台“备份”支持按类别导出数据库数据，文件保存在 `DATA_DIR` 下对应目录。
- 恢复前建议先停止服务并完整备份 `pg_dump` 与 `/app/data`；恢复接口需要管理员权限，并会按迁移校验结构一致性。
- 自更新只会修改容器内程序文件，升级前请保留上一版本镜像标签。

## 账号与安全

- 首次管理员创建后，请登录立即修改默认设置并关闭不需要的注册入口（启动完成后公开注册接口不可用）。
- 密码以 bcrypt（cost 10）保存；旧格式口令登录成功后自动升级。
- 登录限速由服务端按键（用户名/IP）统计，达到阈值临时封禁；管理端“安全/登录限制”可查询与解除。
- REST API Key 有 `admin` 与 `readonly` 两种；只读 Key 只能 GET/HEAD，以及白名单中的极少数 POST。为 AI 助手创建 MCP Key 时请按工具最小授权（`read:*` 足够完成查询，写操作与维护提案才需要 `write:maintenance`/`propose:maintenance`）。
- 管理端无内置 HTTPS；暴露到公网前请置于带证书的反向代理之后，并限制管理端口来源。

## 集群（可选）

- 主节点：`BBMS_NODE_ROLE=primary`，配置固定 `BBMS_CLUSTER_SECRET`（≥32 字符）。
- 边缘节点：`BBMS_NODE_ROLE=edge`、`BBMS_PRIMARY_URL=http://主节点:8961`、相同的 `BBMS_NODE_ID` 之外需唯一、配置相同的 `BBMS_CLUSTER_SECRET`；edge 节点仍需能够访问同一 Redis/数据库或使用主节点代理的配置。
- 节点信息与资产同步状态见管理端集群页或 `GET /System/Cluster`。

## 常见问题

| 现象 | 排查 |
| --- | --- |
| 启动日志报 `Configure BBMS_SETUP_TOKEN...` | 设置 `BBMS_SETUP_TOKEN`（≥32 字符）后重启 |
| 报 `path is outside BBMS_MEDIA_ROOTS` | 把实际容器内媒体路径加入 `BBMS_MEDIA_ROOTS` |
| 数据库连接失败 | 检查 `DATABASE_URL` 或 `DB_*`、PostgreSQL 是否就绪、密码与库名 |
| 迁移失败 | 查看 `migrations` 表的 `error`，不要手工改迁移文件校验值 |
| 图片/封面不显示 | `/app/data` 必须可写，检查 `IMAGE_CACHE_MAX_GB` 与磁盘空间 |
| 播放 404/403 | 确认媒体目录挂载路径与 `BBMS_MEDIA_ROOTS` 一致，用户是否有该库访问权限；查 `media_access_events` |
