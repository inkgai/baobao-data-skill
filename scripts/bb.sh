#!/usr/bin/env bash
# 选题爆爆 /v1 调用器。查询：bb.sh '/v1/path?query'
# 记录灵感：bb.sh POST /v1/topics < inspiration.json
# 修改灵感：bb.sh PATCH /v1/topics/123 < inspiration-edit.json
# BAOBAO_DATA_API_KEY（兼容 MONAO_API_KEY）；BAOBAO_DATA_REQUEST_ID 可恢复同一次查询。
set -euo pipefail

fail() {
  printf '{"error":{"code":"%s","message":"%s"}}\n' "$1" "$2"
  exit 2
}

KEY="${BAOBAO_DATA_API_KEY:-${MONAO_API_KEY:-}}"
BASE="${BAOBAO_DATA_BASE:-https://data.inkgai.com}"
if [ -z "$KEY" ]; then
  fail NO_KEY '未配置 BAOBAO_DATA_API_KEY，请到 https://sso.inkgai.com/home/apikey 获取后 export'
fi
if [[ "$KEY" =~ [[:cntrl:]] ]]; then
  fail BAD_KEY 'API Key 不得包含控制字符'
fi

METHOD=GET
if [ "$#" -eq 1 ]; then
  TARGET="$1"
elif [ "$#" -eq 2 ] && [ "$1" = POST ] && [ "$2" = /v1/topics ]; then
  METHOD=POST
  TARGET="$2"
elif [ "$#" -eq 2 ] && [ "$1" = PATCH ] && [[ "$2" =~ ^/v1/topics/([1-9][0-9]{0,15})$ ]] \
  && [ "${BASH_REMATCH[1]}" -le 9007199254740991 ]; then
  METHOD=PATCH
  TARGET="$2"
else
  fail BAD_ARGS '用法：bb.sh /v1/path?query；记录灵感：bb.sh POST /v1/topics；修改灵感：bb.sh PATCH /v1/topics/正整数；写入 JSON 由 stdin 提供'
fi

# URL 路径不接受转义、点段、反斜线或其他可改变路由/目标的字符。
ROUTE="${TARGET%%\?*}"
if [[ ! "$ROUTE" =~ ^/v1/[A-Za-z0-9_-]+(/[A-Za-z0-9_-]+)*/?$ ]] \
  || [[ "$TARGET" =~ [[:space:][:cntrl:]] ]] || [[ "$TARGET" == *'#'* ]] || [[ "$TARGET" == *'\'* ]]; then
  fail BAD_ARGS '仅支持安全的 /v1/ 路径；查询值须 URL 编码'
fi

# 不把 Key 发往任意环境地址。保留带端口的 loopback 地址用于本地假服务器验证。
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

CURL_ARGS=(--disable --globoff --silent --show-error --max-time 30 --retry 0
  --proto '=http,https' --noproxy 'localhost,127.0.0.1,::1'
  --header "X-API-KEY: $KEY" --header 'Accept: application/json')

if [ "$METHOD" = POST ] || [ "$METHOD" = PATCH ]; then
  if ! command -v jq >/dev/null 2>&1; then
    fail MISSING_DEPENDENCY '记录或修改灵感需要 jq 验证 JSON'
  fi
  # 读到 EOF 保留所有换行；原始 NUL 不是合法 JSON，拒绝以免被 Bash 静默丢弃。
  BODY=
  if IFS= read -r -d '' BODY; then
    fail BAD_BODY 'JSON 不得包含原始 NUL 字节'
  fi
  if [ "$METHOD" = POST ]; then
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
  # 记录非密钥的请求编号；结果未知时，可人工用同一编号和同一路径恢复，绝不自动重试。
  printf 'Idempotency-Key: %s\n' "$REQUEST_ID" >&2
  curl "${CURL_ARGS[@]}" --get --header "Idempotency-Key: $REQUEST_ID" --url "$BASE$TARGET"
fi
