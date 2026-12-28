# 13 平台地址解析（拆图文 · 无水印原图 · 视频 ASR 口播逐字稿）

底层直连 `inkgai-link-parser`（三级降本路由 + L1/L2 持久化缓存 + SenseVoice ASR 语音转写），对外通过爆爆数据统一 `ak_...` API Key 与 TOC 平台通用积分结算。

## 1. 支持的 13 大平台清单

| 平台分组 | 平台名称 | `parser_platform` | 默认形态 | 支持输入示例 |
|---|---|---|---|---|
| **五大核心主阵地** | 微信公众号（含小绿书贴图） | `wechat_mp` | `article` | `https://mp.weixin.qq.com/s/...` |
| **五大核心主阵地** | 小红书（图文 & 视频笔记） | `xiaohongshu` | `image_text` | `https://www.xiaohongshu.com/explore/...`、`xhslink.com/...`、App 分享口令 |
| **五大核心主阵地** | 抖音（短视频 & 图文） | `douyin` | `video` | `https://v.douyin.com/...`、`douyin.com/video/...`、抖音分享口令 |
| **五大核心主阵地** | 微信视频号 | `wechat_sph` | `video` | `https://weixin.qq.com/sph/...` |
| **五大核心主阵地** | 今日头条（头条号） | `toutiao` | `article` | `https://www.toutiao.com/article/...`、`m.toutiao.com/...` |
| **扩展支持平台** | B站（哔哩哔哩） | `bilibili` | `video` | `https://www.bilibili.com/video/BV...`、`b23.tv/...` |
| **扩展支持平台** | 快手 | `kuaishou` | `video` | `https://v.kuaishou.com/...` |
| **扩展支持平台** | 微博 | `weibo` | `image_text` | `https://weibo.com/...`、`m.weibo.cn/detail/...`、`t.cn/...` |
| **扩展支持平台** | 携程旅拍 / 游记 | `ctrip` | `image_text` | `https://m.ctrip.com/webapp/you/...` |
| **扩展支持平台** | YouTube | `youtube` | `video` | `https://www.youtube.com/watch?v=...`、`youtu.be/...` |
| **扩展支持平台** | TikTok | `tiktok` | `video` | `https://www.tiktok.com/@user/video/...`、`vm.tiktok.com/...` |
| **扩展支持平台** | X (Twitter) | `x` | `image_text` | `https://x.com/user/status/...` |
| **扩展支持平台** | Instagram | `instagram` | `image_text` | `https://www.instagram.com/p/...`、`/reel/...` |

> 注：知乎、百家号与电商商品页不在支持列表内，入口将直接返回 `400 UNSUPPORTED_PLATFORM`（`0` 扣费）。

---

## 2. 接口契约与公平计费规则

### 2.1 单条解析：`POST /v1/parse/url`（MCP 工具：`extract_post_from_url`）

**请求 JSON**：
- `url` (`string`, 必填, 4–3000 字符)：单条作品链接或包含链接的整段 App 分享口令。
- `include_transcript` (`boolean`, 默认 `true`)：是否自动提取视频字幕或启动 ASR 语音转写口播逐字稿。
- `force_refresh` (`boolean`, 默认 `false`)：是否跳过缓存强制重新拉取。

**计费标尺**：
- `include_transcript: false`，或作品本身为图文/无有效口播音频（`has_transcript === false`）：自动按 **`2` 通用积分** 结算（预留的 4 分自动退回 2 分差价）。
- `include_transcript: true` 且成功返回视频字幕或 ASR 口播逐字稿（`has_transcript === true`）：按 **`4` 通用积分** 结算。
- 链接无效、不支持或上游全部通道解析失败：**`0` 积分（自动撤单不扣费）**。

### 2.2 批量并发解析：`POST /v1/parse/batch`（MCP 工具：`extract_posts_batch`）

**请求 JSON**：
- `urls` (`string[]`, 必填, `1–10` 条)：链接或分享口令数组，服务端并发解析。
- `include_transcript` (`boolean`, 默认 `true`)
- `force_refresh` (`boolean`, 默认 `false`)

**计费标尺**：
- 逐条独立核算：成功的图文条扣 `2` 分、成功的视频逐字稿条扣 `4` 分、**单批内失败的条目扣 `0` 分**；若整批全部失败则整体撤单扣 `0` 分。

---

## 3. 核心返回字段说明（`data`）

| 字段 | 类型 | 说明 |
|---|---|---|
| `platform_label` | `string` | 中文平台名（如 `小红书`、`抖音`、`微信公众号`） |
| `canonical_item_id` | `string \| null` | 平台作品唯一 ID |
| `resolved_url` | `string` | 短链展开后的标准链接 |
| `content_type` | `string \| null` | `article`（长文）/ `image_text`（图文笔记）/ `video`（视频） |
| `title` | `string \| null` | 作品标题 |
| `author` | `string \| null` | 作者 / 账号昵称 |
| `content_text` | `string \| null` | 干净图文正文或视频文字简介 |
| `transcript` | `string \| null` | 提取出的完整视频口播逐字稿 |
| `transcript_status` | `string` | `asr`（语音转写）/ `subtitle`（原生字幕）/ `skipped_too_long`（超过时长上限仅保简介）/ `no_audio`（无有效人声）/ `none`（纯图文） |
| `markdown_content` | `string \| null` | 已拼好标题、作者、正文与口播逐字稿的完整 Markdown 文本 |
| `images` | `string[]` | 无水印高清原图 URL 数组 |
| `cover_url` / `video_url` | `string \| null` | 封面图 URL / 视频直链（注意平台 CDN 防盗链时效） |
| `duration_sec` | `number \| null` | 视频时长（秒） |
| `cache_hit` | `boolean` | 是否命中缓存秒回 |
| `charged_credits` | `number` | 该条实际结算的通用积分（`2` 或 `4`） |
