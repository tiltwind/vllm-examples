#!/usr/bin/env bash
# 启动 vLLM 的 OpenAI 兼容服务（后台运行，日志写入 logs/serve.log）。
# 前台运行改用：FOREGROUND=1 ./scripts/serve.sh

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

if [[ ! -x "$VENV/bin/vllm" ]]; then
  echo "错误：未找到 $VENV/bin/vllm，请先执行 ./scripts/install.sh" >&2
  exit 1
fi

mkdir -p "$LOG_DIR"

if [[ -f "$PID_FILE" ]] && kill -0 "$(cat "$PID_FILE")" 2>/dev/null; then
  echo "服务已在运行（pid $(cat "$PID_FILE")），如需重启：./scripts/stop.sh && $0" >&2
  exit 1
fi

# vLLM 单进程要打开大量文件句柄，macOS 默认 256/2048 偏低
ulimit -n 8192 2>/dev/null || true

ARGS=(
  serve "$MODEL"
  --served-model-name "$SERVED_NAME"
  --host "$HOST"
  --port "$PORT"
  --max-model-len "$MAX_MODEL_LEN"
)

# Qwen3 系列的思考内容需要 reasoning parser 才会拆到 reasoning_content 字段
if [[ -n "${REASONING_PARSER:-}" ]]; then
  ARGS+=(--reasoning-parser "$REASONING_PARSER")
fi

# 工具调用（function calling），Qwen 系列用 hermes 解析器
if [[ "${ENABLE_TOOLS:-0}" == "1" ]]; then
  ARGS+=(--enable-auto-tool-choice --tool-call-parser hermes)
fi

echo ">>> 模型      : $MODEL"
echo ">>> 对外名称  : $SERVED_NAME"
echo ">>> 监听地址  : $BASE_URL"
echo ">>> 上下文    : $MAX_MODEL_LEN"

if [[ "${FOREGROUND:-0}" == "1" ]]; then
  exec "$VENV/bin/vllm" "${ARGS[@]}"
fi

nohup "$VENV/bin/vllm" "${ARGS[@]}" > "$LOG_FILE" 2>&1 &
echo $! > "$PID_FILE"
echo ">>> 已后台启动，pid $(cat "$PID_FILE")，日志：$LOG_FILE"
echo ">>> 等待服务就绪（首次运行需下载模型，可能数分钟）..."

for _ in $(seq 1 600); do
  if curl -fsS --max-time 2 "$BASE_URL/health" >/dev/null 2>&1; then
    echo ">>> 服务已就绪：$BASE_URL"
    exit 0
  fi
  if ! kill -0 "$(cat "$PID_FILE")" 2>/dev/null; then
    echo "错误：进程已退出，日志末尾：" >&2
    tail -30 "$LOG_FILE" >&2
    exit 1
  fi
  sleep 2
done

echo "错误：等待超时（20 分钟），请检查 $LOG_FILE" >&2
exit 1
