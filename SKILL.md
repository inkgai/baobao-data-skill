---
name: baobao-data-skill
description: 查询选题爆爆（data.inkgai.com）的公众号、头条号、小红书爆文与纯标题匹配、公共选题、热点、账号精选库、个人灵感和收藏；按用户要求记录或修改个人灵感的正文与标签。用于找选题素材、看榜单、找参考账号或保存、修改想法，无需用户明确提到 API。写文章或修改订阅、收藏不属于此技能。
---

# 选题爆爆 · 选题素材

查询使用 GET，记录灵感用 `POST /v1/topics`，修改本人灵感的正文或标签用 `PATCH /v1/topics/:id`。写入前先读 [灵感记录与修改](references/topics.md)，统一用 `scripts/bb.sh` 调用。以下命令从当前 Skill 的安装目录执行（即本 `SKILL.md` 所在目录），不要假定固定的工具或安装路径：

```bash
S=./scripts/bb.sh
"$S" '/v1/articles?platform=wx&order_by=read_num&page_size=20'
```

## 鉴权（第一次用先检查）

`bb.sh` 读环境变量 `BAOBAO_DATA_API_KEY`（兼容旧名 `MONAO_API_KEY`）。如果返回 `NO_KEY`：

1. 让用户打开 https://sso.inkgai.com/home/apikey 登录，创建或复制一把 `ak_...` 开头的 key
2. 让用户在 `~/.zshrc` 里加 `export BAOBAO_DATA_API_KEY=ak_...`，然后 `source ~/.zshrc`

不要让用户把 key 贴进对话，也不要把 key 拼进 URL。

Skill / 开放 `/v1/*` API：有效选题爆爆会员和管理员沿用原权益、免按次费。其他用户仅在**当前有效铁粉圈资格、个人按量开关开启、已主动确认当前知情协议**都满足时，可每个成功 GET / HEAD 请求付 **0.2 墨豆/请求（折合0.02元/请求）**，与返回条数无关，空结果也计费；列表、详情、筛选配置和每页查询分别计费。开关默认关闭，网页「个人设置」或[墨豆钱包](https://data.inkgai.com/wallet)可管理，Web 与 Skill/API 共用；首次由用户主动阅读并勾选[知情协议](https://data.inkgai.com/metered-query-agreement)，Agent 不代替接受协议或擅自开启扣费。非铁粉圈用户引导开会员或加入铁粉圈。

`GET /v1/metered-query/settings` 可免费查看本人开关、当前协议和资格；不要为验证 Key 发送收费查询。设置写入必须基于用户明确操作，不能因普通内容查询请求自动开启。网页爆文库第 1 页限 20 条、选题中心第 1 页限 12 条免费，更多列表内容由会员或已开启的按量访问提供；小程序原生会员规则保持。`POST /v1/topics` 记录灵感、`PATCH /v1/topics/:id` 修改灵感均不扣查询费，无需会员或开启按量查询；修改前按需 GET 详情仍遵循查询计费规则。鉴权、参数、限流或业务查询错误不扣费；超时或 `BILLING_UNAVAILABLE` 可能意味着回执未知，不能认定未扣款。关闭后停止新的按量准入和非会员按量内容展示，已提交请求仍可能完成结算；历史消费记录保留。

公众号、头条和小红书查询需要 `posts:read`，个人灵感/收藏及订阅查询需要 `feed:read`，公共选题/账号精选库/搜索/热榜需要 `search:read`，记录或修改灵感需要 `topics:write`。这些 scope 由本应用固定映射，SSO 不提供逐 Key 权限选择，不要求用户手动配置 scope。GET 对应的 HEAD 也受同一权限和计费规则约束。

向用户说明符合资格且已主动开启的非会员按请求计费，按任务需要控制查询次数；不要为验证 Key 或会员另发测试查询，也不要自动重试收费查询。网络超时或支付结果未知时保留请求编号并报告；记录或修改灵感失败、超时也不自动重发，先核对实际内容。

普通用户响应不含文章全文（包括会员）；`has_content=true` 只说明库中存在正文，不表示 API 会返回。小红书详情本身只含简介与榜单快照，任何身份都没有笔记全文。

**中文参数必须先 URL 编码**：`q=$(jq -rn --arg v 'AI 创业' '$v|@uri')`。

## 墨豆余额、消费记录与充值

让用户登录同一个 SSO 账号，打开 [墨豆钱包](https://data.inkgai.com/wallet)，查看真实余额和本人的查询消费记录。只有已确认的记录算作已扣费；待确认不能当作未扣款。查看网页钱包不需要额外发送收费查询来验证 Key。

[统一钱包充值入口](https://www.inkgai.com/account/wallet)：**仅铁粉圈成员支持墨豆充值**，最终资格由统一钱包核验。选题爆爆会员与铁粉圈成员资格分别核验；需要了解圈子时可打开 [墨云铁粉圈](https://circle.inkgai.com/c/moyun)。充值或开通会员由用户自行决定，不自动下单、充值或付款。

遇到 `INSUFFICIENT_BEANS` 时给出钱包及充值链接，并说明充值限制。充值后如需恢复当前价格的原查询，仍使用原 Idempotency-Key 和完全相同的路径、参数。旧版本 0.02 或 0.2 墨豆待确认订单仅核对原回执，不会按新价格再次提交；遇到 QUERY_PRICE_CHANGED 由用户确认后另发新价格查询，遇到 BILLING_REVIEW_REQUIRED 保留原编号等待核验。

## 按用户意图选查询

| 用户想要 | 接口 |
|---|---|
| 公众号爆文（10w+、低粉爆文、按赛道） | `/v1/articles?platform=wx` |
| 头条号爆文 | `/v1/articles?platform=toutiao` |
| 小红书爆款笔记、分类榜、历史榜单 | `/v1/xhs/viral-notes`，先读 [小红书查询说明](references/xiaohongshu.md) |
| 小红书笔记详情 | `/v1/xhs/viral-notes/:id`，保留列表的日期、轮次、分类 |
| 纯标题查询公众号/头条/小红书 | 对应爆文列表加 `q=…&search_field=title`，是包含匹配 |
| 按话题搜公众号素材（相关度排序） | `/v1/search?q=…`，会召回正文/摘要，不是纯标题查询 |
| 公共选题库 | `/v1/topic-center`，见 [选题与个人素材](references/topics.md) |
| 账号精选库、按赛道找参考账号 | `/v1/benchmark-accounts`，见 [账号精选库](references/benchmark-accounts.md) |
| 我订阅的号最近发了啥 / 我订阅了哪些号 | `/v1/feed`、`/v1/feed/sources` |
| 热点热榜 | `/v1/hot-rank/overview`、`/v1/hot-rank?channel_id=` |
| 我的灵感 / 我的收藏 | `/v1/topics?kind=inspiration` / `?kind=material`，见 [选题与个人素材](references/topics.md) |
| 记录用户的灵感 | `POST /v1/topics`，先读 [灵感记录与查询](references/topics.md) |
| 修改本人灵感的正文或标签 | `PATCH /v1/topics/:id`，先确定唯一 id 与当前 version，见 [灵感修改](references/topics.md) |
| 公众号/头条文章详情 | `/v1/posts?ids=…`（批量）、`/v1/articles/:id`；正文受权限限制 |

### 1 + 2. 爆文库：`/v1/articles`

公众号、头条号用同一个接口，只差 `platform`。

| 参数 | 取值 |
|---|---|
| `platform` | `wx` 公众号 / `toutiao` 头条号 |
| `viral_type` | `10w_plus`（10 万+）/ `low_fans`（低粉爆文，**只有公众号支持**，头条号传了会报 400） |
| `category` | 赛道码，公众号用拼音（`keji` 科技、`yuer` 育儿、`caijing` 财经…），头条号用数字码；完整表见 `references/categories.md` |
| `q` | 标题关键词（包含匹配，最长 128 字符） |
| `search_field` | 省略保留原语义；`title` 明确只查标题；此接口原本就只对标题匹配 |
| `min_read` | 最低阅读数 |
| `from` / `to` | 发布时间范围，如 `2026-09-24`（ISO 日期） |
| `order_by` | `published_at`（默认，最新）/ `read_num`（阅读最高）/ `hotness`（热度） |
| `page` / `page_size` | 默认 1 / 20，每页最多 100；分页受服务端上限和限流约束，每页是独立查询请求 |

```bash
# 近 7 天科技赛道公众号阅读最高的 10w+
$S "/v1/articles?platform=wx&category=keji&viral_type=10w_plus&order_by=read_num&from=$(date -v-7d +%F)"
# 头条号最新爆文，标题含「育儿」
$S "/v1/articles?platform=toutiao&search_field=title&q=$(jq -rn --arg v '育儿' '$v|@uri')"
```

返回字段：`id`、`platform`、`title`、`nickname`（号名）、`category`、`content_url`、`published_at`、`read_num`、`like_num`、`share_num`、`comment_count`、`hotness`、`is_10w_plus`、`is_low_fans`。普通会员不返回 `content`；管理员可能收到正文，浏览列表可用 `| jq '.data |= map(del(.content))'` 精简。

### 小红书爆款笔记：`/v1/xhs/viral-notes`

```bash
"$S" '/v1/xhs/viral-notes?order_by=interactive&page_size=10'
```

默认展示最新有数据的榜单日期及该日最近有数据的轮次。支持日期、25 个已配置分类、标题/简介/作者关键词，以及本期新增互动、收藏、点赞排序。省略分类表示跨分类去重；`category=综合全部` 只查一个综合榜。小红书笔记榜与 `/v1/hot-rank?channel_id=8` 热搜榜是不同数据。

读 [references/xiaohongshu.md](references/xiaohongshu.md) 后再做分类、历史日期、指标解读和详情查询。展示榜单日期与本期新增指标；没有阅读量，简介不能当作全文。

### 公众号话题搜索：`/v1/search`

用户要按话题探索（「AI 创业」「大厂裁员」）且接受正文/摘要召回时，用它按相关度排序，**只覆盖公众号**。用户明确说“只查标题”时，使用 `/v1/articles?platform=wx&q=…&search_field=title`，不要改用这个接口。

参数：`q`（必填）、`since`（`today` / `7d` 默认 / `30d` / `all`）、`scope`（`hot` 爆文池，默认 / `subscribed` 我订阅的 / `all`）、`min_read`、`sort`（`relevance` / `published_at` / `read_num`）、`page_size`（最多 50）。

返回多了 `score`（0–10）和 `matched` 命中明细。

### 3. 我的订阅：`/v1/feed`、`/v1/feed/sources`

```bash
$S '/v1/feed/sources'                                   # 我订阅了哪些号
$S '/v1/feed?range=7d&sort=read_num&page_size=20'       # 订阅号近 7 天文章，按阅读排
```

`/v1/feed` 参数：`range`（`today` / `7d` / `30d` / `all`）、`wxid`（只看某个号）、`q`（标题关键词）、`sort`（`published_at` / `read_num`）、`page` / `page_size`（最多 50）。
返回：`title`、`author.name`、`url`、`published_at`、`metrics.read/like/share`、`has_content`。

### 4. 热点：`/v1/hot-rank`

```bash
$S '/v1/hot-rank/overview'          # 30 个榜单各取前 3，适合「今天有什么热点」
$S '/v1/hot-rank?channel_id=1'      # 某个榜的最新完整一批
$S "/v1/hot-rank/trend?channel_id=1&hours=24&title=$(jq -rn --arg v '某热搜' '$v|@uri')"   # 某条热搜 24h 走势
```

常用 `channel_id`：1 微博、2 知乎、3 百度、4 抖音、5 今日头条、7 B 站、8 小红书、10 腾讯新闻、19 澎湃、27 36氪、28 虎嗅、31 IT之家。完整列表：`$S '/v1/hot-rank/channels'`。
返回：`title`、`url`、`hot`（热度值，可能为 null）、`hot_tag`、`rank_no`、`snapshot_at`。overview 里 `status=unavailable` 表示该榜这次没采到，跳过即可。

### 公共选题、个人灵感与收藏

公共选题用 `/v1/topic-center`；自己的灵感和收藏用 `/v1/topics`，通过 `kind=inspiration` 或 `kind=material` 区分。记录用精确的 `POST /v1/topics`，修改本人未删除灵感的正文或标签用 `PATCH /v1/topics/:id`。修改必须携带当前 `version`；正文全量替换，省略 `tags` 保留原标签，`[]` 清空。用户只改部分内容时基于现有正文修改，保留其余内容。不开放收藏、状态、评分、图片、关联素材或删除写入。

参数、返回字段和安全写入示例见 [references/topics.md](references/topics.md)。

### 账号精选库

按月份、赛道和名称查询 `/v1/benchmark-accounts`；先读 [references/benchmark-accounts.md](references/benchmark-accounts.md) 了解筛选码、详情和同名文章的身份边界。

### 公众号/头条文章详情

```bash
$S '/v1/posts?ids=12,34,56'     # 最多 50 个，按入参顺序返回，找不到的放进 missing_ids
$S '/v1/articles/12345'         # 单篇爆文详情，正文受权限限制
```

普通会员用元数据、摘要和原文链接交接素材；只有响应实际包含 `content` 时才能使用正文。小红书 ID 不用于这些文章详情接口，应走专用笔记详情并保留快照身份。

## 选题素材的标准流程

用户说「帮我找几个 X 方向的选题 / 素材」时：

1. 按用户指定的平台和时间范围查询；未指定时选相关素材库。小红书用专用笔记接口，公众号话题探索用 `/v1/search`；纯标题匹配在对应爆文列表传 `search_field=title`。公共选题用 `/v1/topic-center`，参考账号用 `/v1/benchmark-accounts`，订阅用 `/v1/feed`，热搜用 `/v1/hot-rank`。
2. 用户需要避免重复选题时，查 `/v1/topics?kind=material` 并标出已收藏项目；保存想法时按用户要求记录灵感。
3. 提炼候选的标题、平台/作者、该平台真实提供的指标、日期、原文链接及推荐理由。
4. 用户选定后取对应详情。小红书交接简介、快照指标与原文链接；文章正文仅在响应有该字段时交给写作流程。

## 输出要求

- 不要把 JSON 原样贴给用户，整理成编号列表或表格
- 阅读数可写成「10w+」「3.2w」；小红书保留指标原值及近似/下界含义，不补阅读量。榜单日期写准确日期，和发布时间、获取时间区分
- 素材附实际返回的原文链接；灵感、公共选题或账号资料没有链接时不编造链接
- 结果为空时先说明；有必要且符合用户任务时，可放宽关键词或分类再查一次，并说明这是另一次查询请求。用户指定的历史日期不要静默替换；小红书空结果先结合 `meta.status`、分类状态和 `available_dates` 判断

## 错误码

`bb.sh` 保留服务端错误 JSON，HTTP 错误不一定对应非零脚本退出码；读取 `error.code` 判断结果。不会自动重试，也不会跟随重定向。

查询会自动生成 `Idempotency-Key`，并把编号输出到 stderr，正文仍是原始 JSON。要人工恢复结果未知的同一次查询，必须设置 `BAOBAO_DATA_REQUEST_ID` 为原编号，并使用完全相同的路径和查询参数；服务端可返回原响应而不重复扣费。同编号不能用于不同查询。不要把这个恢复机制当作自动重试。

`BAOBAO_DATA_BASE` 只允许正式站 `https://data.inkgai.com` 或带端口的本地 loopback HTTP 测试地址；不允许任意站点、用户信息、额外路径或查询串，避免转发 Key。脚本仅接受安全的 `/v1/…` 路径；POST / PATCH 的路径与 JSON 字段另有限制，均不生成收费查询请求编号。

| 状态码 / code | 处理 |
|---|---|
| `NO_KEY` | 按上面「鉴权」引导用户配置 |
| 401 `UNAUTHORIZED` | key 无效或缺失，让用户到 SSO 检查 key |
| 403 `INSUFFICIENT_SCOPE` / `FORBIDDEN` | 应用能力映射或账号状态不允许此操作；确认 Key 有效，持续报错时由服务方核查，不引导逐 Key 配置权限 |
| 403 `MEMBERSHIP_REQUIRED` / `METERED_CIRCLE_REQUIRED` | 提示开通 https://data.inkgai.com/membership 或加入 https://circle.inkgai.com/c/moyun；只有当前铁粉圈成员可以按量使用 |
| 403 `METERED_ACCESS_REVOKED` | 按量关闭、尚未开启或协议需要更新；引导用户到个人设置自行确认，不代替接受协议或开启 |
| 503 `METERED_ELIGIBILITY_UNAVAILABLE` | 资格暂不可核验，不重试收费查询或改用旧资格 |
| 409 `QUERY_PRICE_CHANGED` / 503 `BILLING_REVIEW_REQUIRED` | 保留旧请求编号和消费记录；前者须用户确认后发新价查询，后者等原扣费核验，不自动换新编号 |
| 402 `INSUFFICIENT_BEANS` | 查看 https://data.inkgai.com/wallet 的余额和消费记录；https://www.inkgai.com/account/wallet 仅铁粉圈成员支持墨豆充值。也可按需开通选题爆爆会员；不循环重试，恢复原查询沿用原编号 |
| 400 `BAD_QUERY` / `BAD_INPUT` / `BAD_BODY` / `UNSUPPORTED_LOW_FANS_PLATFORM` | 参数错，看 message 改 |
| 400 `PAGE_TOO_DEEP` | 用日期、分类或关键词缩小范围，不继续加页码 |
| 413 `QUERY_RESPONSE_TOO_LARGE` | 响应过大，支付前拒绝且不扣费；缩小 `page_size` 后使用新请求编号查询，原 URL 不变重试无法解决 |
| 404 `NOT_FOUND` | 跳过这条 |
| 409 `TOPIC_VERSION_CONFLICT` | 先核对最新正文、标签与 version，重新判断用户要求，不盲目重试覆盖；需要 GET 时遵循查询计费规则 |
| 404 `Route GET:/v1/... not found` | 服务端还没部署这个接口，告诉用户 |
| 405 `METHOD_NOT_ALLOWED` | 仅开放查询、精确 POST 记录灵感和 PATCH 修改本人灵感正文/标签；收藏、状态、评分、删除等去网页操作 |
| 428 `IDEMPOTENCY_KEY_REQUIRED` / 400 `INVALID_IDEMPOTENCY_KEY` | 使用脚本生成的请求编号，或修正固定编号为 8–128 位 ASCII 字母、数字、下划线或短横线 |
| 409 `IDEMPOTENCY_CONFLICT` / `QUERY_IN_PROGRESS` | 编号被其他查询占用或正在处理；保留原编号和查询，不自动重发 |
| 429 / 503（含 `BILLING_UNAVAILABLE`） | 保留错误及请求标识，尊重 Retry-After；不自动重试，支付结果未知时先核查记录 |
| `BAD_BASE` / `BAD_ARGS` / `BAD_BODY` / `BAD_KEY` / `MISSING_DEPENDENCY` | 本地参数、Key 格式或依赖错误，未发请求；按脚本提示修正 |
