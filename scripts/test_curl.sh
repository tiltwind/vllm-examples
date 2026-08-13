#!/usr/bin/env bash
# 用 curl 验证 OpenAI 兼容接口：健康检查 / 模型列表 / chat / completions / 流式。

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

hr() { printf '\n=== %s ===\n' "$1"; }

hr "1. 健康检查 GET /health"
curl -fsS -o /dev/null -w "HTTP %{http_code}\n" "$BASE_URL/health"

hr "2. 模型列表 GET /v1/models"
curl -fsS "$BASE_URL/v1/models" | python3 -m json.tool

hr "3. 对话补全 POST /v1/chat/completions"
curl -fsS "$BASE_URL/v1/chat/completions" \
  -H "Content-Type: application/json" \
  -d "{
    \"model\": \"$SERVED_NAME\",
    \"messages\": [
      {\"role\": \"system\", \"content\": \"你是一个简洁的中文助手。\"},
      {\"role\": \"user\", \"content\": \"用一句话解释什么是 KV Cache。\"}
    ],
    \"max_tokens\": 256,
    \"temperature\": 0.7,
    \"top_p\": 0.8
  }" | python3 -m json.tool

hr "4. 文本补全 POST /v1/completions"
curl -fsS "$BASE_URL/v1/completions" \
  -H "Content-Type: application/json" \
  -d "{
    \"model\": \"$SERVED_NAME\",
    \"prompt\": \"中国的首都是\",
    \"max_tokens\": 16,
    \"temperature\": 0
  }" | python3 -m json.tool

hr "5. 流式输出 stream=true（只显示前 10 个 chunk）"
# 先落盘再截取：直接管道给 head 会让 curl 收到 SIGPIPE 而报 curl: (23)
STREAM_OUT="$(mktemp)"
trap 'rm -f "$STREAM_OUT"' EXIT
curl -fsS -N "$BASE_URL/v1/chat/completions" \
  -H "Content-Type: application/json" \
  -d "{
    \"model\": \"$SERVED_NAME\",
    \"messages\": [{\"role\": \"user\", \"content\": \"从 1 数到 5\"}],
    \"max_tokens\": 64,
    \"stream\": true
  }" > "$STREAM_OUT"
head -10 "$STREAM_OUT"
echo "...（共 $(grep -c '^data: ' "$STREAM_OUT") 个 data 事件）"

printf '\n\n全部验证通过。\n'
