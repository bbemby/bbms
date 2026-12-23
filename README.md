# BBMS

BBMS 是一个自托管的家庭影视媒体库与媒体服务器。单个 Go 服务进程内嵌 Web 管理界面，兼容 Emby 客户端协议，支持在线影视源聚合、元数据刮削、自动整理入库、播放进度同步、智能推荐榜单、以及供 AI 助手调用的 MCP（Model Context Protocol）接口。

本仓库提供可直接运行的容器镜像（GHCR 在线拉取或离线 `docker load` 包）、Docker Compose 部署配置、功能与接口文档，以及用于维护镜像的辅助工具。

## 主要能力

- **媒体库**：电影、剧集自动识别与整理；多版本合并；虚拟媒体库（按类型/厂牌/标签自动聚合）；封面图、缩略图与合集图生成。
- **Emby 兼容**：实现 Emby/Jellyfin 常用 HTTP API，官方 Emby 客户端、Infuse、SenPlayer 等可直连；支持从 Emby 导入用户与密码（bcrypt 自动升级）。
- **在线影视源**：聚合式在线点播源与直播源，规则引擎 + 在线播放线路探测与健康检查；在线内容可映射为虚拟媒体库并以 Emby 方式呈现。
- **元数据刮削**：内置 TV / 电影元数据聚合、多语言标题、海报与背景图、演员信息；支持定时刮削队列、失败重试、NFO 导入导出。
- **播放体验**：直链/代理/转码模式自动选择；外挂字幕自动匹配与字体加载；跨客户端续播；多用户同时观看策略控制。
- **智能维护**：重复文件检测、孤儿文件检查、缺集检查、批量改名、自动备份与恢复、版本升级渠道。
- **安全与多租户**：多用户、每用户媒体库可见范围、家长控制分级、API Key（只读/管理）、登录限流封禁、访问审计。
- **AI 助手接入**：提供 MCP JSON-RPC 接口，AI 可通过受控工具查询媒体库健康状态、播放统计并发起需要管理员批准的维护提案。

## 快速开始（GHCR 镜像）

```bash
docker pull ghcr.io/bbemby/bbms:v1.10.0
docker run -d --name bbms \
  -p 8961:8961 \
  -v /srv/bbms/data:/app/data \
  -v /srv/bbms/media:/media:ro \
  --add-host=host.docker.internal:host-gateway \
  -e DATABASE_URL='postgres://postgres:postgres@host.docker.internal:5432/media_server?sslmode=disable' \
  -e REDIS_HOST=host.docker.internal \
  -e REDIS_PASSWORD=postgres \
  -e FYMS_SETUP_TOKEN='请替换为至少32位随机字符串用于初始化管理员' \
  -e FYMS_MEDIA_ROOTS='/media' \
  ghcr.io/bbemby/bbms:v1.10.0
```

访问 `http://<主机IP>:8961` 打开管理界面完成初始化。

> 推荐使用仓库中的 [`compose.yaml`](compose.yaml)，它已经包含 PostgreSQL 16 与 Redis 7，一条命令即可启动完整服务。

## 快速开始（离线镜像包）

从本仓库 `dist/parts/` 还原，或从 Releases 下载同一个 `bbms-v1.10.0-amd64.tar.gz`：

```bash
python tools/assemble_image.py
docker load -i dist/bbms-v1.10.0-amd64.tar.gz
docker images | grep bbms
docker run -d --name bbms -p 8961:8961 -v bbms_data:/app/data bbms:latest
```

注意离线镜像加载后同样需要可访问的 PostgreSQL（redis 可选），请用 `compose.yaml` 或自行提供数据库。

## 目录结构

| 路径 | 说明 |
| --- | --- |
| [`Dockerfile`](Dockerfile) | 从压缩二进制与迁移脚本构建 `bbms` 镜像 |
| [`compose.yaml`](compose.yaml) | Docker Compose 一键部署（bbms + PostgreSQL + Redis） |
| [`images/bbms/`](images/bbms/) | 镜像 OCI 描述：`manifest.json`、`config.json`、各层摘要清单 |
| [`dist/parts/`](dist/parts/) | 离线 `docker load` 镜像归档的分片（8 MiB 一片）与校验文件 |
| [`dist/image-meta.json`](dist/image-meta.json) | 镜像 digest、层 digest、二进制哈希 |
| [`bin/`](bin/README.md) | 可执行程序说明（主程序 `bbms.gz` 作为 Release 附件提供） |
| [`runtime/`](runtime/) | 迁移脚本（172 个 SQL）与初始配置说明 |
| [`engineering/`](engineering/) | 工程参考：路由表、MCP 工具定义、数据库表清单 |
| [`tools/`](tools/) | 还原离线包、校验镜像完整性、推送 GHCR 脚本 |
| [`docs/`](docs/) | 功能、接口、部署、运维文档 |

## 文档

- [功能与接口总览](docs/API.md)
- [部署与配置](docs/DEPLOY.md)
- [运维手册](docs/OPERATIONS.md)
- [镜像与发布](docs/IMAGE.md)

## 端口

| 端口 | 协议 | 说明 |
| --- | --- | --- |
| 8961 | TCP/HTTP | 主服务端口：Web 管理界面、Emby 兼容 API、MCP 接口 |

容器内固定监听 `8961`（可用 `PORT` 环境变量改）。（默认 `PORT=8961`。）

## 版本

当前版本 `v1.10.0`，镜像 `ghcr.io/bbemby/bbms:v1.10.0` / `ghcr.io/bbemby/bbms:latest`。
