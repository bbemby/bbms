# 部署与配置

## 运行要求

- Linux amd64（镜像为 `linux/amd64`，arm64 主机需开启仿真）
- PostgreSQL 13 及以上（推荐 16）；Redis 7（可选，但强烈建议）
- 建议 2 GB 以上可用内存；媒体探测依赖镜像内的 `ffprobe/ffmpeg`

## 使用 Docker Compose（推荐）

```bash
cp .env.example .env
# 编辑 .env：至少修改 BBMS_SETUP_TOKEN、数据库密码、MEDIA_DIR
docker compose up -d
docker compose logs -f bbms
```

启动后访问 `http://<主机IP>:8961`。首次启动时，BBMS 会自动在 PostgreSQL 中创建并升级全部数据库结构（`migrations` 表记录已执行的脚本及校验值）。容器启动日志出现 `BBMS`/监听提示即表示服务就绪。

## 使用已有数据库和 Redis

```bash
docker run -d --name bbms \
  -p 8961:8961 \
  -v /srv/bbms/data:/app/data \
  -v /srv/bbms/media:/media:ro \
  -e DATABASE_URL='postgres://postgres:postgres@192.168.1.10:5432/media_server?sslmode=disable' \
  -e REDIS_HOST=192.168.1.11 -e REDIS_PASSWORD=redispass \
  -e BBMS_SETUP_TOKEN='your-long-random-token-at-least-32-chars' \
  -e BBMS_MEDIA_ROOTS='/media' \
  ghcr.io/bbemby/bbms:v1.10.0
```

也可以把 `DB_HOST/DB_PORT/DB_NAME/DB_USER/DB_PASSWORD` 分开提供，`DATABASE_URL` 优先。

## 首次初始化

1. 启动前设置 `BBMS_SETUP_TOKEN`（至少 32 个字符），否则空库无法初始化管理员。
2. 打开 Web 管理界面，按向导创建第一个管理员账号（向 `/Startup/User` 提交，随后 `/Startup/Complete`）。
3. 在“媒体库”中添加媒体目录（必须是 `BBMS_MEDIA_ROOTS` 允许的容器内路径，或在其子目录下）。
4. 添加在线影视源并设置同步计划（可选）。
5. 为其他家庭成员创建普通用户并分配可见媒体库。

## 环境变量参考

| 变量 | 默认值 | 说明 |
| --- | --- | --- |
| `PORT` | `8961` | 主 HTTP 监听端口；容器 EXPOSE 8961 |
| `SERVER_NAME` | `bbms` | 服务显示名称 |
| `DATA_DIR` | `data`（镜像中设为 `/app/data`） | 数据根目录，包含 `cache/`、`logs/`、`sources/` 等 |
| `DATABASE_URL` | 空 | 完整 PostgreSQL 连接串，优先于下方分项 |
| `DB_HOST` / `DB_PORT` | `localhost` / `5432` | PostgreSQL 地址 |
| `DB_NAME` / `DB_USER` / `DB_PASSWORD` | `media_server` / `postgres` / `postgres` | 数据库名与凭据 |
| `DB_POOL_MAX` / `DB_POOL_MIN` | `40` / `2` | 连接池上限/下限 |
| `DB_POOL_MAX_IDLE_SECONDS` / `DB_POOL_MAX_LIFETIME_SECONDS` | `300` / `1800` | 连接空闲与最长存活 |
| `REDIS_HOST` / `REDIS_PORT` | `127.0.0.1` / `6379` | Redis 地址 |
| `REDIS_PASSWORD` / `REDIS_KEY_PREFIX` | 空 | 密码与键前缀 |
| `BBMS_REDIS_REQUIRED` | 见说明 | 集群/非主节点默认要求 Redis 可用 |
| `BBMS_NODE_ROLE` | `primary` | `primary` 或 `edge`；edge 不执行数据库迁移，依赖主节点 |
| `BBMS_NODE_ID` | 自动生成 | 节点标识，存于 `DATA_DIR/server-id` 一类文件 |
| `BBMS_PRIMARY_URL` / `BBMS_CLUSTER_SECRET` | 空 | edge 回连主节点地址与共享密钥；资产同步开启时密钥至少 32 字符 |
| `BBMS_ASSET_SYNC_ENABLED` / `BBMS_ASSET_SYNC_INTERVAL_SECONDS` / `BBMS_ASSET_SCAN_INTERVAL_SECONDS` | 主节点默认开启 / `15` / `60` | 集群资产同步 |
| `BBMS_SETUP_TOKEN` | 空 | 首次初始化口令，至少 32 字符 |
| `BBMS_MEDIA_ROOTS` | 空 | 允许的媒体根目录白名单，逗号分隔；为空时拒绝扫描 |
| `IMAGE_CACHE_MAX_GB` / `IMAGE_MEMORY_CACHE_MB` | `5` / `128` | 图片磁盘与内存缓存 |
| `BBMS_UPDATE_IMAGE_REPO` / `BBMS_UPDATE_GITHUB_REPO` | 空 | 版本更新检查来源（镜像仓库/GitHub 仓库） |
| `BBMS_TRUSTED_PROXIES` | 空 | 受信反向代理 CIDR 列表，逗号分隔 |
| `BBMS_PPROF_ADDR` | 空 | 启用 pprof 调试端口（建议仅回环） |
| `BBMS_CONSOLE_LOG_LEVEL` / `BBMS_FILE_LOG_LEVEL` | `info` | 控制台/文件日志级别 |
| `BBMS_NOTIFY_WORKERS` / `BBMS_SQL_SLOW_MS` | 默认 | 通知并发与慢 SQL 阈值 |
| `TZ` | `Asia/Shanghai` | 时区 |

> 环境变量保留 `BBMS_` 前缀是为了与现有部署脚本兼容。

## 数据持久化

| 容器路径 | 说明 |
| --- | --- |
| `/app/data` | 必需可写：日志 `logs/`、图片缓存 `cache/images/`、更新临时目录 `update/`、生成的密钥等 |
| `/media`（示例挂载点） | 媒体文件；按需只读挂载 |
| `/app/migrations` | 数据库迁移 SQL，镜像内置，只读即可 |

备份时至少备份 PostgreSQL 数据库与 `/app/data`；应用后台“备份”功能也支持导出与恢复。

## 健康检查

镜像内置 `HEALTHCHECK CMD ["/app/bbms", "healthcheck"]`：向本机 `http://127.0.0.1:${PORT}/System/Ping` 发请求，2 秒内返回 200 即健康。

## 反向代理

BBMS 管理端和 Emby API 共用 8961 端口。放到 Caddy/Nginx 后面时，建议：

- 保留 `/emby/`、`/System/`、`/Items/`、`/Users/`、`/Videos/` 等路径原样转发，不要改写路径。
- 大文件播放需关闭代理缓冲（Nginx `proxy_buffering off; proxy_request_buffering off;`）。
- 若代理与容器不在同一台机器，设置 `BBMS_TRUSTED_PROXIES` 为代理地址段，确保客户端 IP 统计与访问控制生效。
