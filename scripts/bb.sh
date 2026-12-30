#!/usr/bin/env bash
# 爆爆数据 Agent Skill 安全调用器 (bb.sh V2)
# - 7 大高频场景：printf '{"days":7}' | bb.sh POST /v1/scenarios/wx-10w
# - 13 平台单链/口令拆稿与扒逐字稿：printf '{"url":"...","include_transcript":true}' | bb.sh POST /v1/parse/url
# - 13 平台批量并发解析（≤10条）：printf '{"urls":["..."],"include_transcript":true}' | bb.sh POST /v1/parse/batch
# - 0 积分记灵感 / 改灵感：bb.sh POST /v1/topics < inspiration.json | bb.sh PATCH /v1/topics/123 < edit.json
# - 存量 GET 查询：bb.sh '/v1/path?query'
# 环境变量：BAOBAO_DATA_API_KEY（兼容 BAOBAO_API_KEY / MONAO_API_KEY）
set -euo pipefail

fail() {
  printf '{"error":{"code":"%s","message":"%s"}}\n' "$1" "$2"
  exit 2
}

KEY="${BAOBAO_DATA_API_KEY:-${BAOBAO_API_KEY:-${MONAO_API_KEY:-}}}"
BASE="${BAOBAO_DATA_BASE:-https://data.inkgai.com}"
if [ -z "$KEY" ]; then
  fail NO_KEY '未配置 BAOBAO_DATA_API_KEY，请到 https://sso.inkgai.com/home/apikey 获取 ak_ 开头密钥后 export'
fi
if [[ "$KEY" =~ [[:cntrl:]] ]]; then
  fail BAD_KEY 'API Key 不得包含控制字符'
fi

METHOD=GET
SCENARIO_WRITE=0
TIMEOUT_SEC=30
if [ "$#" -eq 1 ]; then
  TARGET="$1"
elif [ "$#" -eq 2 ] && [ "$1" = POST ] && [ "$2" = /v1/topics ]; then
  METHOD=POST
  TARGET="$2"
elif [ "$#" -eq 2 ] && [ "$1" = POST ] && [[ "$2" =~ ^/v1/(scenarios/(wx-10w|wx-hot|toutiao-hot|xhs-viral|rising-hotspots|short-video-virals|viral-motifs|extract-url|extract-batch|benchmark-accounts|inspirations|quota)|parse/(url|batch))$ ]]; then
  METHOD=POST
  SCENARIO_WRITE=1
  TARGET="$2"
  if [[ "$2" =~ ^/v1/(parse/(url|batch)|scenarios/extract-(url|batch))$ ]]; then
    TIMEOUT_SEC=65
  fi
elif [ "$#" -eq 2 ] && [ "$1" = PATCH ] && [[ "$2" =~ ^/v1/topics/([1-9][0-9]{0,15})$ ]] \
  && [ "${BASH_REMATCH[1]}" -le 9007199254740991 ]; then
  METHOD=PATCH
  TARGET="$2"
else
  fail BAD_ARGS '用法：场景调用 bb.sh POST /v1/scenarios/<slug>；地址解析 bb.sh POST /v1/parse/url 或 /v1/parse/batch；记灵感 bb.sh POST /v1/topics；改灵感 bb.sh PATCH /v1/topics/正整数；GET 查询 bb.sh /v1/path?query'
fi

# URL 路径不接受转义、点段、反斜线或其他可改变路由/目标的字符。
ROUTE="${TARGET%%\?*}"
if [[ ! "$ROUTE" =~ ^/v1/[A-Za-z0-9_-]+(/[A-Za-z0-9_-]+)*/?$ ]] \
  || [[ "$TARGET" =~ [[:space:][:cntrl:]] ]] || [[ "$TARGET" == *'#'* ]] || [[ "$TARGET" == *'\'* ]]; then
  fail BAD_ARGS '仅支持安全的 /v1/ 路径；查询值须 URL 编码'
fi

# 不把 Key 发往任意外部地址。保留带端口的 loopback 地址用于本地离线测试验证。
BASE="${BASE%/}"
if [ "$BASE" != https://data.inkgai.com ]; then
  if [[ "$BASE" =~ ^http://(127\.0\.0\.1|localhost|\[::1\]):([0-9]{1,5})$ ]]; then
    PORT="${BASH_REMATCH[2]}"
    if [ "$((10#$PORT))" -lt 1 ] || [ "$((10#$PORT))" -gt 65535 ]; then
      fail BAD_BASE '本地测试端口必须为 1–65535'
    fi
  else
    fail BAD_BASE 'BAOBAO_DATA_BASE 仅允许 https://data.inkgai.com 或带端口的本地 loopback HTTP 地址'
  fi
fi

CURL_ARGS=(--disable --globoff --silent --show-error --max-time "$TIMEOUT_SEC" --retry 0
  --proto '=http,https' --noproxy 'localhost,127.0.0.1,::1'
  --header "X-API-KEY: $KEY" --header 'Accept: application/json')

if [ "$METHOD" = POST ] || [ "$METHOD" = PATCH ]; then
  if ! command -v jq >/dev/null 2>&1; then
    fail MISSING_DEPENDENCY 'POST / PATCH 调用需要 jq 校验 JSON 输入'
  fi
  # 读到 EOF 保留所有换行；原始 NUL 不是合法 JSON，拒绝以免被 Bash 静默丢弃。
  BODY=
  if IFS= read -r -d '' BODY; then
    fail BAD_BODY 'JSON 不得包含原始 NUL 字节'
  fi
  if [ "$SCENARIO_WRITE" -eq 1 ]; then
    VALIDATOR='length == 1 and (.[0] | type == "object")'
    BODY_ERROR='场景与地址解析参数须为单份 JSON 对象'
  elif [ "$METHOD" = POST ]; then
    VALIDATOR='
    length == 1 and (.[0] |
      type == "object" and ((keys - ["body", "tags"]) | length == 0) and
      (.body | type == "string" and length >= 1 and length <= 30000) and
      (if has("tags") then
        (.tags | type == "array" and length <= 30 and all(.[]; type == "string"))
       else true end))
    '
    BODY_ERROR='只接受一份 JSON 对象，含必填 body 字符串和可选 tags 字符串数组'
  else
    VALIDATOR='
    length == 1 and (.[0] |
      type == "object" and ((keys - ["body", "tags", "version"]) | length == 0) and
      (.version | type == "number" and . >= 1 and . <= 9007199254740991 and floor == .) and
      (has("body") or has("tags")) and
      (if has("body") then
        (.body | type == "string" and length >= 1 and length <= 30000)
       else true end) and
      (if has("tags") then
        (.tags | type == "array" and length <= 30 and all(.[]; type == "string"))
       else true end))
    '
    BODY_ERROR='只接受一份 JSON 对象，含必填正安全整数 version，以及 body 字符串或 tags 字符串数组中的至少一个'
  fi
  if ! printf '%s' "$BODY" | jq -e -s "$VALIDATOR" >/dev/null 2>&1; then
    fail BAD_BODY "$BODY_ERROR"
  fi
  printf '%s' "$BODY" | curl "${CURL_ARGS[@]}" --request "$METHOD" \
    --header 'Content-Type: application/json' --data-binary @- --url "$BASE$TARGET"
else
  REQUEST_ID="${BAOBAO_DATA_REQUEST_ID:-}"
  if [ -z "$REQUEST_ID" ]; then
    REQUEST_ID=$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')
  fi
  if [[ ! "$REQUEST_ID" =~ ^[A-Za-z0-9_-]{8,128}$ ]]; then
    fail BAD_ARGS 'BAOBAO_DATA_REQUEST_ID 须为 8–128 位 ASCII 字母、数字、下划线或短横线'
  fi
  printf 'Idempotency-Key: %s\n' "$REQUEST_ID" >&2
  curl "${CURL_ARGS[@]}" --get --header "Idempotency-Key: $REQUEST_ID" --url "$BASE$TARGET"
fi
