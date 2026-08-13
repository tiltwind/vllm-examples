#!/usr/bin/env bash
# 停止后台运行的 vLLM 服务。

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

if [[ ! -f "$PID_FILE" ]]; then
  echo "未找到 $PID_FILE，服务可能未通过 serve.sh 启动"
  pkill -f "vllm serve" 2>/dev/null && echo "已按进程名清理残留的 vllm serve" || true
  exit 0
fi

PID="$(cat "$PID_FILE")"
if kill -0 "$PID" 2>/dev/null; then
  kill "$PID"
  for _ in $(seq 1 30); do
    kill -0 "$PID" 2>/dev/null || break
    sleep 1
  done
  kill -0 "$PID" 2>/dev/null && kill -9 "$PID" || true
  echo "已停止 pid $PID"
else
  echo "pid $PID 已不存在"
fi
rm -f "$PID_FILE"
