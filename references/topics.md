# 公共选题、个人灵感与收藏

所有查询遵循入口中的按请求计费规则。个人记录始终绑定 API Key 所属用户，不接受调用方指定用户。

## 公共选题库：GET /v1/topic-center

需要 `search:read`。普通用户只看已采纳 `selected` 的公共选题；这不是个人灵感或收藏库。

```bash
S=./scripts/bb.sh
"$S" '/v1/topic-center?page_size=10'
q=$(jq -rn --arg v 'AI' '$v|@uri')
"$S" "/v1/topic-center?q=$q&origin=viral&page_size=10"
```

| 参数 | 取值 |
|---|---|
| `date` | `YYYY-MM-DD`；省略时选最新可用日期，以 `meta.date` 为准 |
| `track` | 赛道 code，从 `/v1/topic-center/tracks` 获取，不使用文章分类码 |
| `origin` | `viral` 爆文 / `hotspot` 热点 / `mixed` 混合 / `manual` 人工 |
| `status` | `draft` / `selected` / `rejected`；普通用户始终只看到 `selected` |
| `q` | 最长 200 字符 |
| `page` / `page_size` | 默认 1 / 20；页码最多 10000，每页最多 100 |

列表返回 `{data: [...], meta: {total, page, page_size, counts, date}}`。选题包括 `id`、`topic_date`、`track_code/name`、`title`、`angles`、`why_hot`、`risk`、`origin`、`status`、`references`、`heat_level` 等。`heat_level` 是编辑评定的 1–3 级热度或 null，不是阅读数。

`GET /v1/topic-center/:id` 查详情；`/config` 返回今天和最新选题日期等配置，`/tracks` 返回赛道。先复用已知日期/赛道，按需查配置，避免额外收费请求。管理素材、渠道、生成、采纳和推送不开放给本 Skill。

## 个人查询：GET /v1/topics

需要 `feed:read`。

```bash
"$S" '/v1/topics?kind=inspiration&archive=active&page_size=20'
"$S" '/v1/topics?kind=material&page_size=20'
q=$(jq -rn --arg v 'AI 创业' '$v|@uri')
"$S" "/v1/topics?kind=inspiration&q=$q"
```

| 参数 | 取值 |
|---|---|
| `kind` | `inspiration` 灵感 / `material` 收藏素材；省略查询全部 |
| `q` / `tag` | 关键词最长 255 字符；标签最长 40 字符，中文需 URL 编码 |
| `archive` | `active` / `archived`，不能与 `status` 同传 |
| `view` | `active` 正常记录（默认）/ `trash` 回收站 |
| `sort` | `updated` / `score_desc` / `score_asc` / `created` / `created_asc` |
| `min_score` / `max_score` | 0–100 |
| `score_state` | `all` / `unrated` / `rated` / `stale` |
| `status` | `idea` 待整理 / `planned` 待创作 / `archived` 已归档；兼容旧值 `writing` / `published` |
| `platform` | `wx` / `toutiao` / `xhs` |
| `page` / `page_size` | 默认 1 / 20；每页最多 100 |

列表返回 `data` 与 `meta.total/page/page_size/counts/trash_total`。记录含 `id`、`version`、`kind`、`body`、`tags`、`title`、`angle`、`notes`、`status`、`platform`、评分与时间等。灵感优先展示 `body`；旧记录可能需要结合 `title/angle/notes`。收藏来源包括 `source_title/url/nickname/read_num` 等；小红书没有阅读量，不能把占位值当真实阅读数。

`GET /v1/topics/:id` 查自己的详情；`GET /v1/topics/tags?kind=inspiration` 查自己的标签，可加 `archive=active|archived`。无需为了确认刚保存或修改成功而再查一次，直接使用 POST / PATCH 返回值及其中的新 `version`。

## 记录灵感：POST /v1/topics

仅在用户要求保存想法或已授权记录时调用，需要 `topics:write`。不把普通查找素材的请求扩大为写入。记录、修改灵感均不扣查询费，无需会员或开启按量查询；GET 查询仍遵循原计费规则。

JSON 仅接受 `body` 和可选的 `tags`：

- `body` 必填，1–30000 字符，去掉可识别的 `#标签` 后仍须有正文。标题由正文首个非空行生成，全文保留。
- `tags` 可选，最多 30 个，每个 1–40 字符，仅文字、数字、下划线、短横线和斜线，不带 `#`；保留大小写并去重。省略时从正文的 `#标签` 提取；`[]` 表示不使用标签。
- 不传 `user_id`、`post_id`、`title`、评分、图片或关联素材等字段。服务端严格拒绝这些字段，不开放收藏写入。

从 stdin 传入 JSON，避免把灵感正文当命令执行或塞进 URL：

```bash
# 用 jq 构造 JSON，正文里的引号与换行会正确转义
jq -n --arg body '从用户评论反推选题：对比 AI 工具入门前后的三个真实变化。' \
  '{body: $body, tags: ["AI", "选题"]}' | "$S" POST /v1/topics
```

脚本只允许这个精确 POST 路径，不允许 query 或子路径；需要 jq 检查 JSON 对象、字段白名单和基础类型，完整内容校验由服务端完成。成功返回 201 `{data: {...}}`，保留 `id` 与 `version`，展示已保存的正文摘要和标签。

不要自动重试写入。若网络中断、超时或结果未知，说明保存结果未确认；按用户要求查询灵感库核对后再决定是否重录。

## 修改灵感：PATCH /v1/topics/:id

仅在用户明确要求修改或已授权修改时调用，需要 `topics:write`。只可修改 API Key 本人名下、未删除的 `inspiration`，不接受指定 `user_id`；管理员也不能用此接口修改他人记录。

先确定唯一记录 `id` 和当前 `version`，优先复用已有列表、POST 或 PATCH 返回值。记录指代不明确时先澄清；缺少版本时才按需 `GET /v1/topics/:id`，该详情查询遵循原查询权限与计费规则。不能为了免费写入而省略版本，也不为确认写入成功追加查询。

JSON 严格只接受 `body`、`tags`、`version`：

- `version` 必填，为当前正安全整数（1–9007199254740991）。路径中的 `id` 也必须在同一范围，不能有前导零、query、尾斜线或其他子路径。
- `body` 与 `tags` 至少提供一个。`body` 如提供，为 1–30000 字符，去掉可识别的 `#标签` 后仍须有正文；它会**全量替换正文**，标题随正文首个非空行派生。用户仅修改某句或某段时，在现有完整正文上应用修改，保留其余内容；缺少原正文时按需查详情，不能只提交片段。
- `tags` 如提供，按记录灵感时相同的标签规则校验。省略 `tags` 会保留原标签，`[]` 清空；修改正文不会自动从新正文的 `#标签` 提取标签。
- 不传 `title`、`kind`、状态、评分、删除、图片、关联素材或其他字段，不修改收藏素材。

```bash
# 已确认本人灵感 id=123、当前 version=4；替换完整正文并保留原标签
jq -n --arg body '修改后的标题
保留的原有段落。
按用户要求修改的完整段落。' --argjson version 4 \
  '{version: $version, body: $body}' | "$S" PATCH /v1/topics/123

# 使用上次成功返回的新 version=5，仅清空标签，正文不变
printf '%s' '{"version":5,"tags":[]}' | "$S" PATCH /v1/topics/123
```

成功返回 200 `{data: {...}}`，保留新 `version`，向用户说明已修改的正文或标签。`bb.sh` 原样传输 stdin JSON，不跟随重定向、不自动重试；POST / PATCH 均不生成收费查询的 Idempotency-Key。

409 `TOPIC_VERSION_CONFLICT` 表示已有较新版本，先核对最新正文、标签和版本，再按用户要求判断如何修改；不要只换成新版本盲目重试。缺少最新内容时按需 GET，遵循查询计费规则。网络中断、超时或结果未知时不自动重发，先说明结果未确认，再按用户要求查询核对。400 `BAD_BODY` 等参数错误按服务端 message 修正；404 `NOT_FOUND` 不假定记录可编辑。405 `METHOD_NOT_ALLOWED` 表示方法或路径超出开放范围。收藏、状态、评分、删除、图片和关联素材写入去 [选题爆爆网页](https://data.inkgai.com/topics)。
