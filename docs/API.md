# BBMS API 参考
本文档列出 BBMS 对外提供的 HTTP 接口、认证方式与 MCP 工具。所有路径均相对于主服务地址（默认 `http://<host>:8961`）。
完整机器可读清单见 [`engineering/reference/routes.json`](../engineering/reference/routes.json) 与 [`routes.csv`](../engineering/reference/routes.csv)。

## 认证

BBMS 的接口分为公开、用户会话与管理员三类。
- **访问令牌（access token）**：调用 `POST /Users/AuthenticateByName` 登录获得（响应字段中的 `AccessToken`），之后在请求头携带 `X-Emby-Token: <token>` 或 `Authorization: Bearer <token>`。官方 Emby 客户端使用的 `X-Emby-Authorization: MediaBrowser Client="...", Device="...", DeviceId="...", Version="...", Token="..."` 同样受支持；`X-MediaBrowser-Token` 也可携带。
- **会话**：令牌对应一次登录会话，管理器会追踪设备与客户端信息并在有效使用时滑动续期；管理员会话空闲上限 90 天。登出使用 `POST /Sessions/Logout`。
- **REST API Key**：在管理端“API Key”中创建。`access=admin` 的 Key 拥有完整管理员能力；`access=readonly` 的 Key 仅允许读取（GET/HEAD）以及极少数白名单写入（例如部分上报接口）。Key 可以放在同一个 `X-Emby-Token`/`Authorization: Bearer` 头，或查询参数 `api_key=`。
- **MCP Key**：`is_mcp=true` 的 Key 专用于 `/mcp`，能力由 `scopes` 按工具限定（见下文 MCP 一节）。
- **首次初始化**：空库状态下，启动管理员创建流程需要请求中携带与 `FYMS_SETUP_TOKEN` 环境变量一致的口令。初始化完成后该入口关闭。
- **反向代理**：若前置代理，请将代理地址段加入 `FYMS_TRUSTED_PROXIES`，否则客户端 IP 识别与限流可能不准确。

失败语义：缺少或无效令牌返回 `401`；已认证但缺少管理员权限返回 `403`；不存在的路径或对象返回 `404`。

## 路由索引
共 447 条已登记路由，按功能模块分组（同一路径可能同时支持多个方法）。

### 公开端点
| 方法 | 路径 | 说明 |
| --- | --- | --- |
| `GET` | `/System/Ping` | 心跳检测，健康检查使用 |
| `POST` | `/System/Ping` | 心跳检测 |
| `GET` | `/System/Info/Public` | 公开的服务器名称、版本与 ID |
| `GET` | `/System/Info` | 服务器信息（认证后返回更多字段） |
| `GET` | `/system/info` | 同上（小写路径别名） |
| `GET` | `/system/info/public` | 同上（小写路径别名） |
| `GET` | `/Branding/Configuration` | 品牌配置（名称、图标等） |
| `GET` | `/Users/Public` | 可见的公开用户列表 |
| `POST` | `/Users/AuthenticateByName` | 用户名/密码登录，返回访问令牌 |
| `POST` | `/Users/authenticatebyname` | 同上（小写路径别名） |
| `GET` | `/Startup/Configuration` | 启动向导配置 |
| `GET` | `/Startup/User` | 启动管理员状态 |
| `POST` | `/Startup/User` | 在空库上创建第一个管理员（需要初始化口令） |
| `POST` | `/Startup/Complete` | 标记初始化完成 |

### 功能模块

#### 在线媒体源与在线库（Online media）

模块：`internal/source/online/httpapi`，共 78 条。

| 方法 | 路径 |
| --- | --- |
| `GET` | `/api/online-media/catalog` |
| `GET` | `/api/online-media/categories` |
| `GET` | `/api/online-media/detail` |
| `PUT` | `/api/online-media/favorite` |
| `GET` | `/api/online-media/libraries` |
| `GET` | `/api/online-media/libraries/:id/cover` |
| `HEAD` | `/api/online-media/libraries/:id/cover` |
| `GET` | `/api/online-media/libraries/:id/facets` |
| `GET` | `/api/online-media/libraries/:id/items` |
| `GET` | `/api/online-media/manage/config/export` |
| `POST` | `/api/online-media/manage/config/import` |
| `GET` | `/api/online-media/manage/emby` |
| `PUT` | `/api/online-media/manage/emby` |
| `GET` | `/api/online-media/manage/engines` |
| `GET` | `/api/online-media/manage/export` |
| `DELETE` | `/api/online-media/manage/groups/:id` |
| `GET` | `/api/online-media/manage/groups/:id` |
| `PUT` | `/api/online-media/manage/groups/:id` |
| `DELETE` | `/api/online-media/manage/groups/:id/members/:member` |
| `GET` | `/api/online-media/manage/groups/backfill` |
| `POST` | `/api/online-media/manage/groups/backfill` |
| `GET` | `/api/online-media/manage/groups/settings` |
| `PUT` | `/api/online-media/manage/groups/settings` |
| `GET` | `/api/online-media/manage/groups/titles` |
| `POST` | `/api/online-media/manage/import` |
| `DELETE` | `/api/online-media/manage/libraries/:id` |
| `GET` | `/api/online-media/manage/libraries/:id` |
| `PUT` | `/api/online-media/manage/libraries/:id` |
| `DELETE` | `/api/online-media/manage/libraries/:id/cover` |
| `GET` | `/api/online-media/manage/libraries/:id/cover` |
| `HEAD` | `/api/online-media/manage/libraries/:id/cover` |
| `POST` | `/api/online-media/manage/libraries/:id/cover/generate` |
| `GET` | `/api/online-media/manage/libraries/:id/rules` |
| `PUT` | `/api/online-media/manage/libraries/:id/rules` |
| `POST` | `/api/online-media/manage/libraries/by-categories` |
| `POST` | `/api/online-media/manage/libraries/by-site` |
| `GET` | `/api/online-media/manage/libraries/category-matrix` |
| `POST` | `/api/online-media/manage/libraries/defaults` |
| `GET` | `/api/online-media/manage/libraries/group-dictionary` |
| `PUT` | `/api/online-media/manage/libraries/group-dictionary` |
| `POST` | `/api/online-media/manage/libraries/group-dictionary/reset` |
| `GET` | `/api/online-media/manage/libraries/name-match` |
| `GET` | `/api/online-media/manage/library-new-notify` |
| `PUT` | `/api/online-media/manage/library-new-notify` |
| `GET` | `/api/online-media/manage/line-health` |
| `POST` | `/api/online-media/manage/rules/eval` |
| `POST` | `/api/online-media/manage/rules/test` |
| `POST` | `/api/online-media/manage/site-tests` |
| `GET` | `/api/online-media/manage/sites` |
| `POST` | `/api/online-media/manage/sites` |
| `DELETE` | `/api/online-media/manage/sites/:id` |
| `PUT` | `/api/online-media/manage/sites/:id` |
| `PUT` | `/api/online-media/manage/sites/:id/category-pages` |
| `POST` | `/api/online-media/manage/sites/:id/check` |
| `GET` | `/api/online-media/manage/sites/:id/export` |
| `POST` | `/api/online-media/manage/sites/:id/line-health/reset` |
| `GET` | `/api/online-media/manage/sites/:id/mirrors` |
| `POST` | `/api/online-media/manage/sites/:id/mirrors/refresh` |
| `PUT` | `/api/online-media/manage/sites/:id/priority` |
| `GET` | `/api/online-media/manage/sites/:id/removal` |
| `POST` | `/api/online-media/manage/sites/:id/restore-unavailable` |
| `POST` | `/api/online-media/manage/sites/:id/sync` |
| `POST` | `/api/online-media/manage/sites/:id/sync-category` |
| `GET` | `/api/online-media/manage/sites/traffic` |
| `GET` | `/api/online-media/manage/subscriptions` |
| `POST` | `/api/online-media/manage/subscriptions` |
| `DELETE` | `/api/online-media/manage/subscriptions/:id` |
| `PUT` | `/api/online-media/manage/subscriptions/:id` |
| `POST` | `/api/online-media/manage/subscriptions/:id/refresh` |
| `GET` | `/api/online-media/manage/sync-settings` |
| `PUT` | `/api/online-media/manage/sync-settings` |
| `GET` | `/api/online-media/manage/sync/runs` |
| `GET` | `/api/online-media/manage/sync/runs/latest` |
| `POST` | `/api/online-media/play` |
| `GET` | `/api/online-media/poster` |
| `HEAD` | `/api/online-media/poster` |
| `GET` | `/api/online-media/search` |
| `GET` | `/api/online-media/shelf` |

#### 媒体库与条目（Library / Items）

模块：`internal/library/httpapi`，共 77 条。

| 方法 | 路径 |
| --- | --- |
| `GET` | `/Genres` |
| `DELETE` | `/Items/:itemId` |
| `GET` | `/Items/:itemId` |
| `POST` | `/Items/:itemId/Delete` |
| `GET` | `/Items/:itemId/DeleteInfo` |
| `GET` | `/Items/:itemId/Similar` |
| `GET` | `/Items/Resume` |
| `POST` | `/Library/Browse` |
| `GET` | `/Library/BrowseDirectories` |
| `POST` | `/Library/CoverArt/GenerateAll` |
| `GET` | `/Library/CoverArt/Styles` |
| `GET` | `/Library/DisplayOrder` |
| `POST` | `/Library/DisplayOrder` |
| `GET` | `/Library/ExplicitLibraries` |
| `POST` | `/Library/ExplicitLibraries` |
| `GET` | `/Library/ExplicitLibraries/:id` |
| `POST` | `/Library/ExplicitLibraries/:id/Members` |
| `DELETE` | `/Library/ExplicitLibraries/:id/Members/:itemId` |
| `PUT` | `/Library/ExplicitLibraries/:id/Members/Order` |
| `POST` | `/Library/ExplicitLibraries/BulkEnable` |
| `GET` | `/Library/ExplicitLibraries/Items/Search` |
| `GET` | `/Library/MediaFolders` |
| `POST` | `/Library/MergeVersions` |
| `GET` | `/Library/Platforms` |
| `POST` | `/Library/Platforms` |
| `DELETE` | `/Library/Platforms/:id` |
| `POST` | `/Library/Platforms/:id/Disable` |
| `POST` | `/Library/Platforms/:id/Enable` |
| `DELETE` | `/Library/Platforms/:id/Image` |
| `POST` | `/Library/Platforms/:id/Image/Generate` |
| `POST` | `/Library/Platforms/:id/Rename` |
| `DELETE` | `/Library/Platforms/:id/Values` |
| `POST` | `/Library/Platforms/:id/Values` |
| `POST` | `/Library/Platforms/Batch` |
| `POST` | `/Library/Platforms/CoverArt/GenerateAll` |
| `GET` | `/Library/Platforms/Discover` |
| `POST` | `/Library/Platforms/Latest` |
| `POST` | `/Library/Platforms/OnlineLatest` |
| `POST` | `/Library/Platforms/ScanFilename` |
| `POST` | `/Library/Platforms/SortOrder` |
| `GET` | `/Library/State` |
| `GET` | `/Library/Tasks/Summary` |
| `DELETE` | `/Library/VirtualFolders` |
| `GET` | `/Library/VirtualFolders` |
| `POST` | `/Library/VirtualFolders` |
| `GET` | `/Library/VirtualFolders/:id` |
| `DELETE` | `/Library/VirtualFolders/:id/Image` |
| `POST` | `/Library/VirtualFolders/:id/Image` |
| `POST` | `/Library/VirtualFolders/:id/Image/Generate` |
| `POST` | `/Library/VirtualFolders/:id/ImageUrl` |
| `POST` | `/Library/VirtualFolders/:id/Visibility` |
| `POST` | `/Library/VirtualFolders/Add` |
| `POST` | `/Library/VirtualFolders/Name` |
| `DELETE` | `/Library/VirtualFolders/Paths` |
| `POST` | `/Library/VirtualFolders/Paths` |
| `GET` | `/Library/VirtualFolders/Query` |
| `POST` | `/Library/VirtualFolders/SortOrder` |
| `POST` | `/Library/VirtualFolders/Update` |
| `GET` | `/Library/VirtualLibraries` |
| `GET` | `/Library/WebFavorites` |
| `GET` | `/Library/WebResume` |
| `GET` | `/Library/WebSearch` |
| `GET` | `/Library/WebSearch/People` |
| `GET` | `/Library/WebViews` |
| `GET` | `/Studios` |
| `GET` | `/Tags` |
| `GET` | `/Users/:userId/Items` |
| `GET` | `/Users/:userId/Items/:itemId` |
| `GET` | `/Users/:userId/Items/Latest` |
| `GET` | `/Users/:userId/Items/LatestBatch` |
| `GET` | `/Users/:userId/Items/Resume` |
| `GET` | `/Users/:userId/Views` |
| `GET` | `/Users/Items` |
| `GET` | `/Users/Items/Latest` |
| `GET` | `/Users/Items/LatestBatch` |
| `GET` | `/Users/Items/Resume` |
| `GET` | `/Users/Views` |

#### Emby 兼容接口（Emby compatibility）

模块：`internal/httpapi/compat`，共 44 条。

| 方法 | 路径 |
| --- | --- |
| `GET` | `/ApiKeys` |
| `POST` | `/ApiKeys` |
| `DELETE` | `/ApiKeys/:keyId` |
| `GET` | `/Artists` |
| `GET` | `/Auth/Keys` |
| `POST` | `/Auth/Keys` |
| `DELETE` | `/Auth/Keys/:keyId` |
| `GET` | `/Channels` |
| `GET` | `/Devices` |
| `GET` | `/Devices/Info` |
| `GET` | `/DisplayPreferences/:id` |
| `POST` | `/DisplayPreferences/:id` |
| `GET` | `/DisplayPreferences/usersettings` |
| `POST` | `/DisplayPreferences/usersettings` |
| `GET` | `/Items` |
| `GET` | `/Items/Counts` |
| `GET` | `/LiveTv/Channels` |
| `GET` | `/LiveTv/Info` |
| `GET` | `/LiveTv/Programs` |
| `GET` | `/Notifications` |
| `GET` | `/Notifications/:userId/Summary` |
| `GET` | `/Notifications/Types` |
| `GET` | `/Persons` |
| `GET` | `/Persons/:name` |
| `GET` | `/Plugins` |
| `GET` | `/Search/Hints` |
| `GET` | `/Sessions` |
| `POST` | `/Sessions/:sessionId/Message` |
| `POST` | `/Sessions/:sessionId/Playing/Stop` |
| `POST` | `/Sessions/Capabilities/Full` |
| `GET` | `/Shows/:seriesId/Episodes` |
| `GET` | `/Shows/:seriesId/Seasons` |
| `GET` | `/Shows/NextUp` |
| `GET` | `/Stats/ActiveSessions` |
| `GET` | `/Users/:userId/FavoriteItems` |
| `GET` | `/Users/:userId/PlayedItems` |
| `GET` | `/emby/emby_users/:configId` |
| `GET` | `/emby/gap_scan/result` |
| `POST` | `/emby/gap_scan/start` |
| `GET` | `/emby/gap_scan/status` |
| `POST` | `/emby/library_check` |
| `GET` | `/emby/media_stats` |
| `POST` | `/emby/season_episodes_check` |
| `POST` | `/user_usage_stats/submit_custom_query` |

#### 元数据刮削（Metadata / Scraper）

模块：`internal/metadata/httpapi`，共 31 条。

| 方法 | 路径 |
| --- | --- |
| `GET` | `/Admin/Metadata/Coverage` |
| `GET` | `/Admin/ScrapeQueue/Breakdown` |
| `GET` | `/Items/:itemId/IdentifyCandidates` |
| `POST` | `/Items/:itemId/IdentifyCandidates/:candidateId/Apply` |
| `POST` | `/Items/:itemId/Scrape` |
| `POST` | `/Items/:itemId/ScrapeByTmdbId` |
| `GET` | `/Items/:itemId/ScrapeHistory` |
| `POST` | `/Items/:itemId/SearchTmdb` |
| `GET` | `/Library/:id/ScrapeConfig` |
| `PUT` | `/Library/:id/ScrapeConfig` |
| `POST` | `/Library/ActorImages/BackfillAll` |
| `GET` | `/Library/ActorImages/Summary` |
| `GET` | `/Library/Backfill/Config` |
| `POST` | `/Library/Backfill/Config` |
| `GET` | `/Library/Backfill/Progress` |
| `GET` | `/Library/Backfill/QueueStats` |
| `POST` | `/Library/Backfill/Reset/EpisodeImage` |
| `POST` | `/Library/Backfill/Reset/Quality` |
| `POST` | `/Library/Backfill/Start` |
| `POST` | `/Library/Backfill/Stop` |
| `POST` | `/Library/Platforms/Rescrape` |
| `GET` | `/Library/Platforms/Rescrape/Progress` |
| `POST` | `/Library/Platforms/Scan` |
| `POST` | `/Library/Scrape/All` |
| `GET` | `/Library/Scrape/Missing` |
| `GET` | `/Library/Scrape/Progress` |
| `POST` | `/Library/Scrape/Stop` |
| `POST` | `/Library/Scrape/Task/:taskId/ApplyCandidate` |
| `GET` | `/Library/Scrape/Unmatched` |
| `POST` | `/Library/Scrape/Unmatched/Apply` |
| `GET` | `/System/Config/Scrape/Defaults` |

#### 排行榜与推荐（Ranking）

模块：`internal/ranking/httpapi`，共 26 条。

| 方法 | 路径 |
| --- | --- |
| `DELETE` | `/Library/ExplicitLibraries/:id/Binding` |
| `PUT` | `/Library/ExplicitLibraries/:id/Binding` |
| `POST` | `/Library/ExplicitLibraries/:id/Ranking/AutoRematch` |
| `PUT` | `/Library/ExplicitLibraries/:id/Ranking/AutoSync` |
| `DELETE` | `/Library/ExplicitLibraries/:id/Ranking/Decisions` |
| `POST` | `/Library/ExplicitLibraries/:id/Ranking/Decisions` |
| `GET` | `/Library/ExplicitLibraries/:id/Ranking/Entries` |
| `POST` | `/Library/ExplicitLibraries/:id/Ranking/FetchLatest` |
| `DELETE` | `/Library/ExplicitLibraries/:id/Ranking/Override` |
| `PUT` | `/Library/ExplicitLibraries/:id/Ranking/Override` |
| `POST` | `/Library/ExplicitLibraries/:id/Ranking/Rematch` |
| `GET` | `/Library/ExplicitLibraries/:id/Ranking/Runs` |
| `GET` | `/Library/ExplicitLibraries/:id/Ranking/Runs/:runId` |
| `GET` | `/Library/ExplicitLibraries/:id/Ranking/Status` |
| `GET` | `/Library/Ranking/AutoRematch` |
| `POST` | `/Library/Ranking/AutoRematch` |
| `PUT` | `/Library/Ranking/AutoSync` |
| `GET` | `/Library/Ranking/BulkSync` |
| `POST` | `/Library/Ranking/BulkSync` |
| `GET` | `/Library/Ranking/Connectors` |
| `POST` | `/Library/Ranking/Connectors` |
| `DELETE` | `/Library/Ranking/Connectors/:id` |
| `PUT` | `/Library/Ranking/Connectors/:id` |
| `POST` | `/Library/Ranking/Connectors/:id/Import` |
| `GET` | `/Library/Ranking/Connectors/:id/Lists` |
| `POST` | `/Library/Ranking/Connectors/:id/Probe` |

#### 用户、登录与启动初始化（Users / Auth / Startup）

模块：`internal/identity/httpapi`，共 23 条。

| 方法 | 路径 |
| --- | --- |
| `DELETE` | `/Admin/Security/LoginLimits` |
| `GET` | `/Admin/Security/LoginLimits` |
| `POST` | `/Sessions/Logout` |
| `POST` | `/Startup/Complete` |
| `GET` | `/Startup/Configuration` |
| `GET` | `/Startup/User` |
| `POST` | `/Startup/User` |
| `POST` | `/System/EmbyMigrate` |
| `GET` | `/Users` |
| `DELETE` | `/Users/:userId` |
| `GET` | `/Users/:userId` |
| `POST` | `/Users/:userId` |
| `POST` | `/Users/:userId/Authenticate` |
| `POST` | `/Users/:userId/Configuration` |
| `POST` | `/Users/:userId/Configuration/Partial` |
| `POST` | `/Users/:userId/Password` |
| `POST` | `/Users/:userId/Policy` |
| `POST` | `/Users/AuthenticateByName` |
| `GET` | `/Users/Me` |
| `POST` | `/Users/New` |
| `GET` | `/Users/Public` |
| `GET` | `/Users/Query` |
| `POST` | `/Users/authenticatebyname` |

#### 任务中心与队列（Task center / Queue）

模块：`internal/tasks/queueview/httpapi`，共 22 条。

| 方法 | 路径 |
| --- | --- |
| `POST` | `/Admin/Ingest/Workers` |
| `GET` | `/Admin/Metrics/Snapshot` |
| `POST` | `/Admin/Refresh/Workers` |
| `GET` | `/Admin/RefreshQueue/Recent` |
| `POST` | `/Admin/RefreshQueue/Retry/:id` |
| `POST` | `/Admin/RefreshQueue/RetryAllFailed` |
| `GET` | `/Admin/RefreshQueue/Stats` |
| `GET` | `/Admin/RefreshQueue/Task/:id` |
| `POST` | `/Admin/Scrape/Cache/Invalidate` |
| `GET` | `/Admin/Scrape/Live` |
| `GET` | `/Admin/Scrape/Live/Stream` |
| `GET` | `/Admin/Scrape/Providers/Status` |
| `POST` | `/Admin/Scrape/Sources/:name/Test` |
| `POST` | `/Admin/Scrape/Workers` |
| `GET` | `/Admin/ScrapeQueue/ByItem/:itemId` |
| `GET` | `/Admin/ScrapeQueue/Recent` |
| `POST` | `/Admin/ScrapeQueue/Retry/:id` |
| `POST` | `/Admin/ScrapeQueue/RetryAllFailed` |
| `GET` | `/Admin/ScrapeQueue/Stats` |
| `DELETE` | `/Admin/ScrapeQueue/Task/:id` |
| `GET` | `/Admin/ScrapeQueue/Task/:id` |
| `DELETE` | `/Admin/ScrapeQueue/Tasks` |

#### 统计与系统指标（Stats / Metrics）

模块：`internal/stats/httpapi`，共 20 条。

| 方法 | 路径 |
| --- | --- |
| `GET` | `/Admin/Overview/MediaCounts` |
| `GET` | `/Stats/BreakdownReport` |
| `GET` | `/Stats/DailyActivity` |
| `GET` | `/Stats/DeviceRanking` |
| `GET` | `/Stats/HourlyReport` |
| `GET` | `/Stats/MediaRanking` |
| `GET` | `/Stats/MediaTraffic` |
| `GET` | `/Stats/PlaybackClients` |
| `GET` | `/Stats/RecentPlayback` |
| `GET` | `/Stats/UserActivity` |
| `GET` | `/Stats/UserUsageRanking` |
| `GET` | `/System/Metrics` |
| `GET` | `/System/Metrics/stream` |
| `GET` | `/Users/:userId/PlaybackHistory` |
| `GET` | `/user_usage_stats/:type/BreakdownReport` |
| `GET` | `/user_usage_stats/HourlyReport` |
| `GET` | `/user_usage_stats/PlayActivity` |
| `GET` | `/user_usage_stats/RecentPlayback` |
| `GET` | `/user_usage_stats/UserUsageRanking` |
| `GET` | `/user_usage_stats/user_activity` |

#### 播放与进度（Playback）

模块：`internal/playback/httpapi`，共 18 条。

| 方法 | 路径 |
| --- | --- |
| `GET` | `/Items/:itemId/PlaybackInfo` |
| `POST` | `/Items/:itemId/PlaybackInfo` |
| `POST` | `/Sessions/Playing` |
| `POST` | `/Sessions/Playing/Progress` |
| `POST` | `/Sessions/Playing/Stopped` |
| `DELETE` | `/Users/:userId/FavoriteItems/:itemId` |
| `POST` | `/Users/:userId/FavoriteItems/:itemId` |
| `POST` | `/Users/:userId/Items/:itemId/HideFromResume` |
| `DELETE` | `/Users/:userId/PlayedItems/:itemId` |
| `POST` | `/Users/:userId/PlayedItems/:itemId` |
| `DELETE` | `/Users/FavoriteItems/:itemId` |
| `POST` | `/Users/FavoriteItems/:itemId` |
| `POST` | `/Users/Items/:itemId/HideFromResume` |
| `DELETE` | `/Users/PlayedItems/:itemId` |
| `POST` | `/Users/PlayedItems/:itemId` |
| `GET` | `/Videos/:itemId/trailer` |
| `HEAD` | `/Videos/:itemId/trailer` |
| `PUT` | `/api/online-media/progress` |

#### 扫描、监控、刷新与 Webhook（Ingestion）

模块：`internal/ingestion/httpapi`，共 16 条。

| 方法 | 路径 |
| --- | --- |
| `POST` | `/Items/:itemId/Refresh` |
| `GET` | `/Library/IngestFilter/Cases` |
| `POST` | `/Library/IngestFilter/Cases/:id` |
| `POST` | `/Library/IngestFilter/Hide` |
| `POST` | `/Library/IngestFilter/Preview` |
| `GET` | `/Library/IngestFilter/Rules` |
| `PUT` | `/Library/IngestFilter/Rules` |
| `POST` | `/Library/Media/Updated` |
| `POST` | `/Library/Monitoring/Reload` |
| `GET` | `/Library/Monitoring/Status` |
| `POST` | `/Library/Refresh` |
| `POST` | `/Library/Refresh/Metadata` |
| `GET` | `/Library/Scan/Progress` |
| `POST` | `/Library/Scan/Stop` |
| `POST` | `/Library/VirtualFolders/:id/Refresh` |
| `POST` | `/Library/Webhook/CloudDrive` |

#### 媒体访问控制（Media access）

模块：`internal/playback/access/httpapi`，共 14 条。

| 方法 | 路径 |
| --- | --- |
| `POST` | `/Admin/MediaAccess/Authorize` |
| `GET` | `/Admin/MediaAccess/BlockHistory` |
| `GET` | `/Admin/MediaAccess/Blocks` |
| `POST` | `/Admin/MediaAccess/Blocks` |
| `DELETE` | `/Admin/MediaAccess/Blocks/:id` |
| `GET` | `/Admin/MediaAccess/Config` |
| `PUT` | `/Admin/MediaAccess/Config` |
| `GET` | `/Admin/MediaAccess/Events` |
| `GET` | `/Admin/MediaAccess/Ranking` |
| `GET` | `/Admin/MediaAccess/Snapshot` |
| `GET` | `/Admin/MediaAccess/Traffic` |
| `GET` | `/Admin/MediaAccess/UserPolicies` |
| `GET` | `/Admin/MediaAccess/Users/:userId/Policy` |
| `PUT` | `/Admin/MediaAccess/Users/:userId/Policy` |

#### 系统设置（System / Settings）

模块：`internal/settings/httpapi`，共 13 条。

| 方法 | 路径 |
| --- | --- |
| `GET` | `/Branding/Configuration` |
| `GET` | `/System/Configuration` |
| `POST` | `/System/Configuration` |
| `GET` | `/System/Info` |
| `GET` | `/System/Info/Public` |
| `GET` | `/System/Logs` |
| `GET` | `/System/Ping` |
| `POST` | `/System/Ping` |
| `POST` | `/System/Restart` |
| `POST` | `/System/Shutdown` |
| `GET` | `/system/info` |
| `GET` | `/system/info/public` |
| `GET` | `/web/ConfigurationPage` |

#### MCP 接口（AI Assistant）

模块：`internal/mcp/httpapi`，共 12 条。

| 方法 | 路径 |
| --- | --- |
| `GET` | `/Mcp/Audit` |
| `POST` | `/Mcp/Keys/:id/Scopes` |
| `GET` | `/Mcp/Proposals` |
| `GET` | `/Mcp/Proposals/:id` |
| `POST` | `/Mcp/Proposals/:id/Execute` |
| `POST` | `/Mcp/Proposals/:id/Items` |
| `POST` | `/Mcp/Proposals/:id/Reject` |
| `GET` | `/Mcp/Scopes` |
| `GET` | `/Mcp/Settings` |
| `POST` | `/Mcp/Settings` |
| `GET` | `/mcp` |
| `POST` | `/mcp` |

#### 版本更新（Updater）

模块：`internal/maintenance/updater/httpapi`，共 8 条。

| 方法 | 路径 |
| --- | --- |
| `POST` | `/System/Update/Apply` |
| `POST` | `/System/Update/ApplyVersion` |
| `POST` | `/System/Update/Channel` |
| `POST` | `/System/Update/Check` |
| `GET` | `/System/Update/Progress` |
| `POST` | `/System/Update/Rollback` |
| `GET` | `/System/Update/Status` |
| `GET` | `/System/Update/Versions` |

#### 任务中心（Tasks）

模块：`internal/tasks/httpapi`，共 8 条。

| 方法 | 路径 |
| --- | --- |
| `GET` | `/Tasks` |
| `GET` | `/Tasks/:kind` |
| `POST` | `/Tasks/:kind/start` |
| `POST` | `/Tasks/:kind/stop` |
| `GET` | `/Tasks/chain` |
| `POST` | `/Tasks/chain` |
| `GET` | `/Tasks/history` |
| `GET` | `/Tasks/stream` |

#### 通知与 Webhook 订阅（Notify）

模块：`internal/notify/httpapi`，共 7 条。

| 方法 | 路径 |
| --- | --- |
| `GET` | `/Admin/Notifications/SamplePayload` |
| `GET` | `/Admin/Notifications/Subscriptions` |
| `POST` | `/Admin/Notifications/Subscriptions` |
| `DELETE` | `/Admin/Notifications/Subscriptions/:id` |
| `PUT` | `/Admin/Notifications/Subscriptions/:id` |
| `POST` | `/Admin/Notifications/Subscriptions/:id/Test` |
| `GET` | `/Admin/Notifications/SupportedEvents` |

#### 备份与恢复（Backup）

模块：`internal/maintenance/backup/httpapi`，共 7 条。

| 方法 | 路径 |
| --- | --- |
| `POST` | `/System/Backup` |
| `GET` | `/System/Backups` |
| `DELETE` | `/System/Backups/:filename` |
| `GET` | `/System/Backups/:filename` |
| `GET` | `/System/Backups/:filename/Summary` |
| `POST` | `/System/Backups/Upload` |
| `POST` | `/System/Restore` |

#### 演员与元数据编辑（Catalog）

模块：`internal/catalog/httpapi`，共 6 条。

| 方法 | 路径 |
| --- | --- |
| `POST` | `/Items/:itemId` |
| `GET` | `/Library/Actors` |
| `DELETE` | `/Library/Actors/:id` |
| `GET` | `/Library/Actors/:id` |
| `PATCH` | `/Library/Actors/:id` |
| `POST` | `/Library/Actors/BulkDelete` |

#### 历史维护（History maintenance）

模块：`internal/maintenance/history/httpapi`，共 5 条。

| 方法 | 路径 |
| --- | --- |
| `POST` | `/Admin/HistoryMaintenance/Execute` |
| `GET` | `/Admin/HistoryMaintenance/Inventory` |
| `POST` | `/Admin/HistoryMaintenance/Preview` |
| `GET` | `/Admin/HistoryMaintenance/Status` |
| `POST` | `/Admin/HistoryMaintenance/Stop` |

#### 集群节点与资产（Cluster）

模块：`internal/cluster/httpapi`，共 3 条。

| 方法 | 路径 |
| --- | --- |
| `GET` | `/Internal/Cluster/Assets/File` |
| `GET` | `/System/Cluster` |
| `DELETE` | `/System/Cluster/Nodes` |

#### 图片与封面（Images）

模块：`internal/images/httpapi`，共 3 条。

| 方法 | 路径 |
| --- | --- |
| `DELETE` | `/Items/:itemId/Images/:imageType` |
| `POST` | `/Items/:itemId/Images/:imageType` |
| `GET` | `/Library/Platforms/Logo` |

#### 媒体探测（Probe）

模块：`internal/mediafile/probe/httpapi`，共 3 条。

| 方法 | 路径 |
| --- | --- |
| `GET` | `/Library/Probe/Progress` |
| `POST` | `/Library/Probe/Start` |
| `POST` | `/Library/Probe/Stop` |

#### 搜索索引管理（Search admin）

模块：`internal/search/httpapi`，共 2 条。

| 方法 | 路径 |
| --- | --- |
| `POST` | `/Admin/Search/Mode` |
| `GET` | `/Admin/Search/Status` |

#### Web 管理界面静态资源（SPA）

模块：`internal/app`，共 1 条。

| 方法 | 路径 |
| --- | --- |
| `STATIC` | `/web/dist` |

## MCP（AI 助手）接口

BBMS 内置 Model Context Protocol 服务端，供 AI 助手查询媒体库状态并在管理员批准后执行维护操作。

- 端点：`POST /mcp`（JSON-RPC 2.0），另注册有 `GET /mcp`。
- 认证：使用在管理端“MCP 设置”中发出的 MCP API Key，按 `scopes` 授权，每个工具声明所需 scope。
- 传输：HTTP 上的 JSON-RPC，请求体形如 `{"jsonrpc":"2.0","id":1,"method":"tools/list"}` / `{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"library_health_report","arguments":{}}}`。
- 管理接口：`/Mcp/Scopes`、`/Mcp/Settings`、`/Mcp/Audit`、`/Mcp/Keys/:id/Scopes`、`/Mcp/Proposals` 系列。
- 所有调用记录在 `mcp_audit_events` 表；未授权工具返回 `denied_scope`，未知工具返回 `unknown_tool`。

### 工具清单

| 工具 | Scope | 说明 |
| --- | --- | --- |
| `find_duplicates` | `read:library` | 重复检测报告（只读，不会删除任何东西）。按置信度分层： - exact：内容指纹与体积完全一致 → 确定重复 - high：同一作品、规格一致、体积接近，但缺指纹 → 需人工核对 … |
| `library_health_report` | `read:ops` | 媒体库体检：刮削缺失、未匹配条目、队列积压与失败、指纹覆盖度、多版本合并情况。这是「例行巡检」的入口——一次调用给出完整结论，不必再逐项去查。 |
| `find_orphan_files` | `read:ops` | 检测断链：数据库里有记录、但磁盘上已经不存在的文件。常见于手动删片或挂载掉线——注意挂载掉线时会整片报断链，发现数量异常多时应先提醒管理员检查挂载，而不是建议清理。 |
| `rescan_library` | `write:maintenance` | 触发全库重新扫描。幂等、可重复执行，不会删除任何文件。扫描期间磁盘 IO 会升高，建议挑播放低峰时段（可先用 playback_trends 查看）。 |
| `merge_versions` | `write:maintenance` | 重算多版本合并：把同一作品的多个文件归并为一个条目下的多个版本。这是全量重算、幂等的，且只改数据库归属关系，不动任何文件。处理「同一影片在库里出现多条」时应优先用它，而不是删除。 |
| `backfill_content_hashes` | `write:maintenance` | 为尚无内容指纹的文件补算指纹（只读取每个文件的首尾各 1MB）。指纹是判定「确定重复」的前提；覆盖度不足时 find_duplicates 只能给出低置信结论。 |
| `library_overview` | `read:library` | 媒体库总览：每个库的条目数、影片/剧集/分集构成、物理文件数、占用空间与最后入库时间。回答「库里有多少东西」「哪个库最大」这类问题时用它，不要逐条目遍历。 |
| `recent_additions` | `read:library` | 最近入库情况：按天 × 库 × 类型汇总的新增数量与体积，并附最近入库的条目清单。注意剧集库一次入库常是几十集，汇报时请同时给出条目数与体积，避免只报数量造成误读。 |
| `search_items` | `read:library` | 按名称/类型/所属库检索条目，返回版本数与占用空间。用于在执行其他操作前定位具体条目。name 留空则按入库时间列出最近的条目。 |
| `propose_dedup` | `propose:maintenance` | 把重复检测的结论写成一份待批准的清理提案。不会删除任何文件——提案生成后需管理员在 FYMS 后台「AI 提案」页面逐项确认才会执行。 默认只纳入 exact（确定重复）组；纳入 … |
| `list_proposals` | `propose:maintenance` | 列出维护提案及其状态（pending/approved/executed/rejected/expired），用于回顾此前提过什么、是否已被处理。 |
| `proposal_detail` | `propose:maintenance` | 查看某份提案的完整明细：每一组、每个文件的处置建议与判定依据。 |
| `playback_top_users` | `read:stats` | 播放排行：时间窗内各用户的播放次数与总时长。回答「谁看得最多」时用它，并在结论里说明口径（按次数还是按时长）与时间范围。 |
| `playback_trends` | `read:stats` | 播放趋势：按天的播放量与最活跃时段。可用于观察使用规律、挑选扫描/维护的低峰窗口。 |
| `recent_playback` | `read:stats` | 最近的播放明细：谁、在什么客户端上、看了什么、看了多久。用于排查具体播放行为。 |

**Scope 说明**

| Scope | 含义 |
| --- | --- |
| `read:library` | 查询媒体库、条目与重复/统计信息（只读） |
| `read:ops` | 巡检类只读：健康报告、孤儿文件 |
| `read:stats` | 播放统计与趋势（只读） |
| `write:maintenance` | 触发幂等维护：重扫、合并多版本、补算内容指纹；不删除文件 |
| `propose:maintenance` | 创建/查看维护提案；删除类操作只会生成等待管理员在后台确认的提案 |

完整工具描述（含参数 schema 摘要）见 [`engineering/reference/mcp_tools.json`](../engineering/reference/mcp_tools.json)。

## Emby 客户端接入

BBMS 实现了 Emby 客户端常用 API，可直接在 Emby 官方 App、Infuse、SenPlayer、Streamyfin 等选择“添加 Emby 服务器”并填写 `http://<host>:8961`。

- 常规入口：`/Users/AuthenticateByName`、`/Users/{id}/Views`、`/Users/{id}/Items`、`/Items/{id}/PlaybackInfo`、`/Videos/{id}/stream`、`/Sessions/Playing*` 等。
- 兼容专用入口（位于 `/emby` 前缀）：`/emby/emby_users/:configId`、`/emby/media_stats`、`/emby/season_episodes_check`、`/emby/library_check`、`/emby/gap_scan/start|status|result`。
- 客户端上报的播放进度会被记录并用于“继续观看”和播放统计。

## 数据结构概览

数据库为 PostgreSQL（`media_server` 库），启动时按 `runtime/migrations/` 中的 172 个迁移脚本建表。主要表族：

| 类别 | 主要表 |
| --- | --- |
| 用户与安全 | `users`、`user_policies`、`user_library_access`、`access_tokens`、`api_keys`、`account_security_events`、`security_enforcement_history` |
| 媒体库 | `libraries`、`items`、`media_versions`、`media_streams`、`external_subtitles`、`persons`、`cast_members`、`genres`、`tags`、`item_images`、`item_external_ids`、`item_genres`、`item_tags`、`platform_libraries` 及 `platform_library_*` |
| 用户行为 | `user_item_data`、`user_media_version_data`、`user_person_data`、`user_ordered_views`、`user_bandwidth_tier` |
| 刮削与任务 | `scrape_queue`、`identify_candidates`、`scrape_match_log`、`task_runs`、`refresh_queue`、`file_monitor_reconcile`、`fs_scan_snapshot` |
| 在线源 | `online_media_sites`、`online_media_categories`、`online_media_titles`、`online_media_playables`、`online_media_libraries`、`online_media_line_health`、`online_media_subscriptions`、`online_visible_*`、`source_*` |
| 排行与榜单 | `ranking_connectors`、`platform_library_entry_*`、`platform_library_match_overrides`、`platform_library_members`、`platform_library_sync_runs` |
| 播放统计与访问审计 | `playback_activity`、`gateway_request_logs`、`gateway_daily_stats`、`gateway_ip_stats`、`media_access_events`、`media_access_blocks`、`media_access_user_policies` |
| 集群与维护 | `cluster_nodes`、`cluster_assets`、`maintenance_proposals`、`maintenance_proposal_items`、`mcp_audit_events`、`system_config` |
| 搜索 | `search_docs`、`search_dirty_keys`、`search_index_state`、`search_shadow_samples` |

表结构以迁移脚本为准，升级时不要手工修改已执行迁移的校验值。
