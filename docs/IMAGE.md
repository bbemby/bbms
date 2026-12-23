# 镜像与发布

## 镜像坐标

| 名称 | 地址 |
| --- | --- |
| GHCR 带版本 | `ghcr.io/bbemby/bbms:v1.10.0` |
| GHCR 最新 | `ghcr.io/bbemby/bbms:latest` |
| GHCR manifest digest | `sha256:f09dcca04bd138af69e097d9cb22ae0342ddb3cf5b4d8065c2d01c1cb1f698d7`（两个标签一致，config digest `sha256:9733f0e2c4813be644a823d721525a7974556abe44d913638e753a364879c0e8`） |
| 离线归档标签 | `ghcr.io/bbemby/bbms:v1.10.0`、`ghcr.io/bbemby/bbms:latest`、`bbms:v1.10.0`、`bbms:latest` |

平台 `linux/amd64`。镜像基于 Debian bookworm-slim，内置 ffmpeg/ffprobe、CA 证书、libstdc++6，运行用户 UID/GID `1000:1000`，工作目录 `/app`，入口 `/app/entrypoint.sh`，主程序 `/app/bbms`，暴露 8961。

## 镜像内容

| 路径 | 说明 |
| --- | --- |
| `/app/bbms` | 静态链接的 amd64 可执行文件（97,288,352 字节） |
| `/app/migrations/` | 172 个 PostgreSQL 迁移脚本 |
| `/app/data/{logs,cache/images,update}` | 持久化数据目录（VOLUME `/app/data`） |
| `/usr/bin/ffmpeg`、`/usr/bin/ffprobe` | 媒体探测与转码依赖 |

## 校验值

完整信息见 [`images/bbms/image-meta.json`](../images/bbms/image-meta.json) 与 [`dist/image-meta.json`](../dist/image-meta.json)。当前离线归档：

| 项 | 值 |
| --- | --- |
| 文件 | `dist/bbms-v1.10.0-amd64.tar.gz` |
| 大小 | 244,834,938 字节 |
| SHA-256 | `79094035d00016d9d6a5f9c6c857886edba1f48eee5403f6728f2467650aeb7f` |
| OCI manifest digest（仓库内 `images/bbms/manifest.json`） | `sha256:6927e685e4daa276b89fa6655c2b6c7a6cfb6ced6b6de5cb3c50a9a920171745` |
| GHCR 实际发布 manifest（Docker v2 schema，内容同上） | `sha256:f09dcca04bd138af69e097d9cb22ae0342ddb3cf5b4d8065c2d01c1cb1f698d7` |
| OCI config digest | `sha256:9733f0e2c4813be644a823d721525a7974556abe44d913638e753a364879c0e8` |
| `/app/bbms` SHA-256 | `f277e0a7ea3c63c74af51c9e047ad8e27777e17d699ada25eb6b86b0441ceff6` |

## 层结构

镜像由 9 个 OCI 层组成：

| 顺序 | 层 | 内容 |
| --- | --- | --- |
| 0 | Debian bookworm 基础系统 | 根文件系统骨架 |
| 1 | 运行时依赖 | `apt` 安装的 `ca-certificates`、`ffmpeg`、`libstdc++6` |
| 2 | 用户层 | 创建 `fyms` 用户（UID/GID 1000）与 home 目录 |
| 3 | 工作目录层 | `WORKDIR /app` |
| 4 | 应用层 | `/app/bbms` 可执行文件（97,288,352 字节，0755） |
| 5 | 迁移脚本层 | `/app/migrations/` 下 172 个 SQL 文件 |
| 6 | 数据目录层 | `/app/data/{logs,cache/images,update}`，属主 fyms |
| 7 | 入口层 | `/app/entrypoint.sh` |
| 8 | 发行层 | 最终 `entrypoint.sh`（`exec /app/bbms "$@"`）与镜像标签、环境变量默认值 |

各层压缩摘要与解压后的 `diff_id` 记录在 [`images/bbms/layer-files.json`](../images/bbms/layer-files.json) 与 `image-meta.json` 中。

## 从源码重建镜像

仓库的 Release 附件已提供压缩主程序 `bbms.gz`，配合仓库内的迁移脚本即可直接本地构建：

```bash
docker build -t bbms:v1.10.0 .
```

或在离线镜像归档可用时，直接使用归档（见上）。仓库不保存未压缩的各层 tar，因此常规部署只需 `docker load` 或 `docker pull`。

## 自动发布到 GHCR

`.github/workflows/publish-image.yml` 在 `workflow_dispatch` 或推送 `v*` 标签时触发：

1. 由 `dist/parts/` 还原离线归档并校验 SHA-256；
2. `docker load` 载入镜像；
3. 使用仓库 `GITHUB_TOKEN` 登录 GHCR，推送 `ghcr.io/<owner>/bbms:v1.10.0` 与 `:latest`。

由于包由仓库自身工作流发布，GHCR 包会自动关联到 GitHub 仓库，公开仓库的匿名拉取无需凭据。

## 本地校验

```bash
python tools/assemble_image.py         # 还原离线包并校验
python tools/check_image.py            # 校验 OCI 描述、层哈希与归档内容
```

发布前可运行 `python tools/check_image.py` 确认 `images/bbms/manifest.json`、`config.json` 与各层摘要一致。
