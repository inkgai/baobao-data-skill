---
name: baobao-data-skill
description: 爆爆数据全能自媒体爆款情报与多平台地址解析技能。当用户需要查询微信公众号10W+爆文、小号低粉爆款、头条号高评爆文、小红书25赛道飙升笔记、抖音小红书头条24h升温热榜、短视频爆款检索、200字去软广爆款母题反推、解析13大平台分享链接或口令提取图文正文无水印原图与视频ASR口播逐字稿（单链或最多10条批量）、查询对标公众号或0积分记录选题灵感时使用。
---

# 爆爆数据（baobao-data）Agent 开放平台全能技能 V2

爆爆数据聚焦国内五大核心自媒体主阵地（**微信公众号 `wx` · 今日头条/头条号 `toutiao` · 小红书 `xhs` · 抖音 `douyin` · 微信视频号 `shipinhao`**），并完整集成 **13 平台地址解析引擎（拆图文 + 无水印图集 + SenseVoice ASR 视频口播逐字稿）**。

所有能力统一结算 **TOC 自营平台通用积分**（与爆爆 AI 写作、超级图图共享同一个积分钱包 + 墨豆自动兜底），上游失败或超时 100% 自动撤单，保证**失败 0 扣费**。

## 1. 两种接入通道（优先选已配好的通道）

1. **云端免安装 MCP Streamable HTTP（若当前宿主已挂载 `baobao-data` MCP 工具则直接调用，无需执行 bash）**：
   - 端点：`https://data.inkgai.com/mcp`（请求头 `X-API-KEY: ak_...`）
   - 提供 12 个高内聚原子工具，Schema 轻量不占上下文。
2. **本地安全脚本 `./scripts/bb.sh`（通用 CLI 通道，仅依赖 `bash`、`curl`、`jq`）**：
   - 自动读取环境变量 `BAOBAO_DATA_API_KEY`（兼容 `BAOBAO_API_KEY` 与旧名 `MONAO_API_KEY`）。
   - 若脚本返回 `NO_KEY`：引导用户打开 https://sso.inkgai.com/home/apikey 登录获取 `ak_` 开头密钥，在终端配置 `export BAOBAO_DATA_API_KEY='ak_...'`（切勿让用户把真实密钥贴进对话或拼进 URL）。

---

## 2. 核心能力路由表与通用积分资费

| 用户真实意图 | `bb.sh` 命令路径 | 对应 MCP 工具名 | 通用积分 | 深入参考 |
|---|---|---|---|---|
| **查公众号 10W+ 天花板爆文** | `POST /v1/scenarios/wx-10w` | `get_wx_10w_articles` | `1` 分/次 | [7大场景参数详单](references/scenarios.md) · [分类码](references/categories.md) |
| **挖掘公众号日常爆文 & 小号低粉爆款** | `POST /v1/scenarios/wx-hot` | `search_wx_hot_articles` | `1` 分/次 | [7大场景参数详单](references/scenarios.md) · [分类码](references/categories.md) |
| **查头条号高阅 / 高评争议爆文** | `POST /v1/scenarios/toutiao-hot` | `search_toutiao_hot_articles` | `1` 分/次 | [7大场景参数详单](references/scenarios.md) · [分类码](references/categories.md) |
| **查小红书 25 垂类本期飙升爆款笔记** | `POST /v1/scenarios/xhs-viral` | `get_xhs_viral_notes` | `1` 分/次 | [小红书25分类与快照规范](references/xiaohongshu.md) |
| **扫描抖音 / 小红书 / 头条 24h 升温热榜** | `POST /v1/scenarios/rising-hotspots` | `scan_rising_hotspots` | `1` 分/次 | [7大场景参数详单](references/scenarios.md) |
| **按关键词搜抖音 / 视频号爆款短视频** | `POST /v1/scenarios/short-video-virals` | `search_short_video_virals` | `2` 分/次 | [7大场景参数详单](references/scenarios.md) |
| **反推同赛道 200 字去软广爆款母题卡** | `POST /v1/scenarios/viral-motifs` | `search_viral_motifs` | `2` 分/次 | [7大场景参数详单](references/scenarios.md) |
| **单条链接 / 分享口令拆图文 & 扒口播逐字稿（13平台）** | `POST /v1/parse/url` | `extract_post_from_url` | 图文 `2` 分 / 视频逐字稿 `4` 分 | [13平台地址解析详单](references/link-parser.md) |
| **批量并发拆解最多 10 条链接 / 口令（13平台）** | `POST /v1/parse/batch` | `extract_posts_batch` | 仅扣成功条 `2–4` 分（失败条 `0` 分） | [13平台地址解析详单](references/link-parser.md) |
| **查支持的 13 大地址解析平台与实时通道状态** | `/v1/parse/platforms` | — | `0` 分（公开免扣费） | [13平台地址解析详单](references/link-parser.md) |
| **检索经过验证的对标公众号精选名录** | `POST /v1/scenarios/benchmark-accounts` | `track_benchmark_accounts` | `1` 分/次 | [对标账号精选边界](references/benchmark-accounts.md) |
| **本人选题灵感随手记 / 改标签 / 关键词查重** | `POST /v1/scenarios/inspirations` 或 `/v1/topics` | `manage_my_inspirations` | **`0` 分（永久免费）** | [灵感记录与乐观锁修改](references/topics.md) |
| **查询当前可用通用积分余额与特权状态** | `/v1/scenarios/quota` | `get_my_quota` | **`0` 分（永久免费）** | [7大场景参数详单](references/scenarios.md) |

> **计费与豁免提示**：
> - 存量有效期内爆爆数据老会员调用本地爆文类场景（`wx-10w` / `wx-hot` / `toutiao-hot` / `xhs-viral` / `rising-hotspots` / `viral-motifs` / `benchmark-accounts`）自动豁免通用积分（`charged_credits = 0`）。
> - 当返回 HTTP `402`（`code: "INSUFFICIENT_CREDITS"`）时，本次未扣费；请直接把响应中的 `recharge_url`（https://www.inkgai.com/membership）发给用户补充平台通用积分，到账后即可重试。

---

## 3. 高频实战命令速查（`./scripts/bb.sh`）

在技能目录下设 `S=./scripts/bb.sh`，所有 POST 参数通过 `jq` 或 `printf` 经 `stdin` 传入，避免 Shell 转义注入：

### 3.1 找爆款选题（公众号 10W+ / 低粉爆款 / 头条 / 小红书 / 升温热榜）

```bash
S=./scripts/bb.sh

# 1. 近 7 天「职场」赛道公众号 10W+ 爆文榜前 15 篇（1 通用积分）
printf '{"category":"zhichang","days":7,"limit":15}' | "$S" POST /v1/scenarios/wx-10w

# 2. 近 7 天公众号「小号低粉爆文」挖掘（小号跑出高阅读，最适合中小创作者对标，1 通用积分）
printf '{"mode":"low_fans_only","days":7,"limit":15}' | "$S" POST /v1/scenarios/wx-hot

# 3. 近 7 天头条号评论互动最热的民生/职场爆文（1 通用积分）
printf '{"sort_by":"comment_count","days":7,"limit":15}' | "$S" POST /v1/scenarios/toutiao-hot

# 4. 小红书「居家装修」垂类本期新增收藏飙升榜前 10 篇（1 通用积分，25 分类见 references/xiaohongshu.md）
jq -n '{category:"居家装修", order_by:"favorite", limit:10}' | "$S" POST /v1/scenarios/xhs-viral

# 5. 扫描抖音、小红书、头条正在上升期的 24h 升温热点（1 通用积分）
printf '{"platforms":["douyin","xhs","toutiao"],"only_rising":true,"limit":15}' | "$S" POST /v1/scenarios/rising-hotspots
```

### 3.2 反推写作骨架（200 字去软广爆款母题卡，防洗稿）

```bash
# 语义召回 5 张去软广 200 字爆款母题卡（开篇钩子 + 痛点切角 + 三步论证骨架，2 通用积分）
jq -n --arg q '35岁职场转型与副业心态' '{query:$q, limit:5}' | "$S" POST /v1/scenarios/viral-motifs
```

### 3.3 多平台地址解析（拆图文 / 无水印原图 / 扒视频 ASR 口播逐字稿）

支持 **微信公众号（含小绿书）、小红书、抖音、微信视频号、今日头条** 五大主阵地，以及 **B站、快手、微博、携程、YouTube、TikTok、X、Instagram** 共 13 大平台。可直接传入**整段 App 分享口令**，服务端自动剥离杂文并展开短链；详细字段见 [13平台地址解析详单](references/link-parser.md)。

```bash
# 单链 / 分享口令拆稿 + 视频口播逐字稿（纯图文或无口播自动只扣 2 分，产出视频逐字稿扣 4 分）
jq -n --arg u '3.85 复制打开抖音看看 https://v.douyin.com/example/' \
  '{url:$u, include_transcript:true}' | "$S" POST /v1/parse/url

# 批量并发拆解最多 10 条链接（仅对成功条目扣 2–4 分，失败条 0 扣费）
jq -n '{
  urls: [
    "https://mp.weixin.qq.com/s/CoQ8GG6f7lD7EADUey13BA",
    "https://www.bilibili.com/video/BV1GJ411x7h7"
  ],
  include_transcript: true
}' | "$S" POST /v1/parse/batch
```

### 3.4 永久免费：查积分余额与记录本人选题灵感（`0` 积分）

```bash
# 查询当前可用通用积分余额与特权状态（0 积分，切勿用收费接口测试 Key！）
"$S" /v1/scenarios/quota

# 将提炼好的选题存入本人灵感库（0 积分，支持 #标签，详见 references/topics.md）
jq -n --arg body '【职场选题】大厂35岁转型的三个反常识现金流切角' \
  '{action:"create", body:$body, tags:["职场","10W+拆解"]}' | "$S" POST /v1/scenarios/inspirations
```

---

## 4. Agent 交付质量与合规准则

1. **严禁洗稿，只学母题与结构**：本地爆文榜接口默认已剥离第三方正文，仅返回标题、互动指标与 AI 标签；拿到爆文或 200 字母题卡后，应为用户提炼「情绪痛点 + 标题公式 + 差异化三要素选题」，不要拼接伪造原文。
2. **解析单链作品时区分正文与口播逐字稿**：调用 `/v1/parse/url` 或 `/v1/parse/batch` 后，分别呈现 `content_text`（图文正文/简介）、`transcript`（视频口播逐字稿，标注 `transcript_status` 为原生字幕或 ASR 语音转写）及 `images`（无水印配图列表）。
3. **控制调用频次、尊重用户钱包**：验证 API Key 或查看余额一律使用 0 积分的 `/v1/scenarios/quota` 或 `/v1/parse/platforms`；不要自动循环重试收费请求，不要未经用户同意擅自批量写入灵感库。
4. **按需查阅细分参考文档**：
   - 需要了解 13 平台链接解析返回结构、批量容错与 `transcript_status` 状态码 → 读 [references/link-parser.md](references/link-parser.md)
   - 需要了解 7 大场景完整入参边界与存量 `/v1/*` 兼容路由 → 读 [references/scenarios.md](references/scenarios.md)
   - 需要传公众号拼音分类码或头条数字分类码 → 读 [references/categories.md](references/categories.md)
   - 需要传小红书 25 个标准中文分类或查早晚快照详情 → 读 [references/xiaohongshu.md](references/xiaohongshu.md)
   - 需要用乐观锁 `version` 修改已有灵感或查收藏素材 → 读 [references/topics.md](references/topics.md)
   - 需要核对对标公众号精选名录的数据口径与同名说明 → 读 [references/benchmark-accounts.md](references/benchmark-accounts.md)
