# 工程参考资料

本目录保存 BBMS 的技术参考数据，供集成、客户端开发与运维脚本使用。

| 文件 | 说明 |
| --- | --- |
| [`reference/routes.json`](reference/routes.json) | 全部 HTTP 路由（447 条）：方法、路径、所属模块、处理函数名 |
| [`reference/routes.csv`](reference/routes.csv) | 同上，CSV 版本 |
| [`reference/mcp_tools.json`](reference/mcp_tools.json) | MCP 工具的机器可读定义：工具名、所需 scope、说明 |
| [`reference/tables.json`](reference/tables.json) | 数据库表名清单（91 张） |
| [`reference/stats.json`](reference/stats.json) | 汇总统计 |

接口用法见 [`../docs/API.md`](../docs/API.md)。数据由镜像内的程序与迁移脚本整理生成，升级版本时随仓库更新。
