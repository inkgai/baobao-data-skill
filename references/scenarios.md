# 7 大高频场景详细参数参考（`/v1/scenarios/*` & MCP Tools）

所有场景统一通过 `POST /v1/scenarios/<slug>`（或 `/api/v1/scenarios/<slug>`）接收单份 JSON 对象，响应结构统一为 `{ "data": {...}, "billing": { "charged_credits": 1, "currency": "general_points", "balance_after": 99 } }`。

## 场景 1：公众号 10W+ 爆文榜
- **路径 / 工具**：`POST /v1/scenarios/wx-10w` ｜ `get_wx_10w_articles`（`1` 通用积分）
- **入参**：
  - `category` (`string`, 可选)：公众号拼音分类码（如 `keji`、`zhichang`、`qinggan`、`caijing`、`yuer`、`ai`，完整表见 `references/categories.md`）
  - `keyword` (`string`, 可选)：标题包含关键词
  - `days` (`number`, 默认 `7`, 范围 `1–90`)：最近 N 天内发布
  - `sort_by` (`"published_at" | "read_num" | "hotness"`, 默认 `"published_at"`)
  - `limit` (`number`, 默认 `15`, 范围 `1–50`)、`page` (`number`, 默认 `1`)

## 场景 2：公众号爆文 & 低粉爆款挖掘
- **路径 / 工具**：`POST /v1/scenarios/wx-hot` ｜ `search_wx_hot_articles`（`1` 通用积分）
- **入参**：
  - `mode` (`"all_hot" | "low_fans_only"`, 默认 `"all_hot"`)：传 `"low_fans_only"` 专门筛选账号历史均阅基线低但单篇跑出高阅读的小号破圈爆款
  - `category` (`string`, 可选)：公众号拼音分类码
  - `keyword` (`string`, 可选)：标题关键词
  - `min_read` (`number`, 可选)：最低阅读数门槛（如 `10000`、`30000`）
  - `days` (`number`, 默认 `7`, 范围 `1–90`)、`limit` (`1–50`)、`page` (`1–100`)

## 场景 3：头条号高热 / 高评爆文雷达
- **路径 / 工具**：`POST /v1/scenarios/toutiao-hot` ｜ `search_toutiao_hot_articles`（`1` 通用积分）
- **入参**：
  - `category` (`string`, 可选)：头条数字分类码（如 `"7"` 科技、`"8"` 财经、`"24"` 故事，见 `references/categories.md`）
  - `keyword` (`string`, 可选)：标题关键词
  - `sort_by` (`"read_num" | "comment_count" | "published_at" | "hotness"`, 默认 `"read_num"`)
  - `days` (`number`, 默认 `7`, 范围 `1–90`)、`limit` (`1–50`)、`page` (`1–100`)

## 场景 4：小红书 25 赛道飙升爆款笔记
- **路径 / 工具**：`POST /v1/scenarios/xhs-viral` ｜ `get_xhs_viral_notes`（`1` 通用积分）
- **入参**：
  - `category` (`string`, 可选)：25 个中文标准分类名之一（如 `"居家装修"`、`"数码科技"`、`"时尚穿搭"`，见 `references/xiaohongshu.md`）；省略则跨全部分类去重
  - `keyword` (`string`, 可选)：匹配标题、简介或作者名
  - `order_by` (`"favorite" | "interactive" | "like"`, 默认 `"interactive"`)：`"favorite"` 按本期新增收藏（种草干货力），`"interactive"` 按本期新增总互动
  - `rank_date` (`YYYY-MM-DD`, 可选)：指定历史快照日期，省略取最新可用期
  - `limit` (`1–50`, 默认 `15`)、`page` (`1–50`)

## 场景 5A：抖音 · 小红书 · 头条 24h 升温热榜
- **路径 / 工具**：`POST /v1/scenarios/rising-hotspots` ｜ `scan_rising_hotspots`（`1` 通用积分）
- **入参**：
  - `platforms` (`Array<"douyin" | "xhs" | "toutiao">`, 默认三平台全选)
  - `keyword` (`string`, 可选)：热搜词过滤
  - `only_rising` (`boolean`, 默认 `true`)：仅保留新上榜或排名爬升斜率大于 0 的上升期热点
  - `limit` (`1–50`, 默认 `20`)

## 场景 5B：抖音 / 视频号爆款短视频关键词检索
- **路径 / 工具**：`POST /v1/scenarios/short-video-virals` ｜ `search_short_video_virals`（`2` 通用积分，24h 共享缓存）
- **入参**：
  - `platform` (`"douyin" | "shipinhao"`, 必填)
  - `keyword` (`string`, 必填, 1–64 字符)
  - `sort_by` (`"hot" | "latest"`, 默认 `"hot"`)、`limit` (`1–20`, 默认 `10`)

## 场景 6：同赛道 200 字去软广爆款母题反推
- **路径 / 工具**：`POST /v1/scenarios/viral-motifs` ｜ `search_viral_motifs`（`2` 通用积分）
- **入参**：
  - `query` (`string`, 必填, 1–200 字符)：想写的选题方向、痛点或自然语言描述
  - `track` (`string`, 可选)：限定一级赛道（如 `"职场"`、`"情感"`、`"科技"`、`"育儿"`）
  - `limit` (`1–10`, 默认 `5`)：返回去软广 200 字母题蒸馏卡（含 `hook`、`pain_point`、`structure_skeleton`、`emotion_trigger`）

## 场景 7B / 7C / 额度自省
- **对标公众号盯盘**：`POST /v1/scenarios/benchmark-accounts` ｜ `track_benchmark_accounts`（`1` 通用积分，`track`、`keyword`、`limit`、`page`）
- **本人灵感库读写**：`POST /v1/scenarios/inspirations` ｜ `manage_my_inspirations`（`0` 积分，`action: "list" | "create" | "update"`，`body`、`tags`、`id`、`version`、`keyword`）
- **通用积分与特权自省**：`GET /v1/scenarios/quota` 或 `POST /v1/scenarios/quota` ｜ `get_my_quota`（`0` 积分）
