# 账号精选库

使用 `GET /v1/benchmark-accounts`，需要 `search:read`，遵循入口中的按请求计费规则。这里是按月份整理的参考资料，不是实时账号排行。

```bash
S=./scripts/bb.sh
"$S" '/v1/benchmark-accounts?page_size=10'
q=$(jq -rn --arg v '科技' '$v|@uri')
"$S" "/v1/benchmark-accounts?q=$q&page_size=10"
```

| 参数 | 取值 |
|---|---|
| `month` | `YYYY-MM`；只接受已收录月份，省略时最新月份 |
| `track` | `t_` 加 12 位十六进制赛道码；从 `/v1/benchmark-accounts/filters` 的对应月份获取，不使用文章分类码 |
| `q` | 账号名称子串匹配，最长 80 字符 |
| `page` / `page_size` | 默认 1 / 24；页码最多 1000，每页最多 30 |

先复用响应和用户已知的月份/赛道；确实需要筛选元数据时才查 `/filters`，其中 `data.default_month` 和 `data.editions[]` 给出可用月份、来源标签、记录数与 `tracks`。每个 GET 都是独立查询请求。

列表返回 `{data: [...], meta: {month, track, q, page, page_size, total, has_more}}`。记录含 `id`（`bench_` 加 24 位十六进制）、`month`、`name`、`platform`（也可能 null）、`track.code/name`、`subtrack`、`post_count_label`、`daily_frequency_label`、`region`、`same_name_count`、`reference_warning`。

- 月份是资料整理期。发文量、频率和地区保留原资料记录，不当作实时或完整月度统计。
- 原资料没有平台账号 ID 或主页，不能凭同名确认身份，不编造主页链接。
- `GET /v1/benchmark-accounts/:id` 返回详情及 `source_label/source_note`。
- `GET /v1/benchmark-accounts/:id/content` 最多返回 6 篇该月站内同名公众号/头条文章。`meta.match=name_only`、`identity_verified=false`，只能作为核对线索；小红书没有此类文章。空数组不代表账号没发文。

输出保留资料月份、赛道、来源说明和同名风险；文章链接只使用接口实际返回的 `content_url`，不要把这些文章认定为已验证的该账号作品。
