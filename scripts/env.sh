#!/usr/bin/env bash
# 公共配置：被其他脚本 source，可用环境变量覆盖任意一项。
# 例：MODEL=mlx-community/Qwen2.5-7B-Instruct-4bit ./scripts/serve.sh

set -euo pipefail

# vllm-metal 安装脚本创建的虚拟环境（官方默认路径）
VENV="${VENV:-$HOME/.venv-vllm-metal}"

# HuggingFace 模型 ID 或本地目录
MODEL="${MODEL:-Qwen/Qwen3.5-0.8B}"

# 对外暴露的模型名（OpenAI 请求里 "model" 字段的值）
SERVED_NAME="${SERVED_NAME:-qwen3.5-0.8b}"

HOST="${HOST:-127.0.0.1}"
PORT="${PORT:-8000}"

# 上下文长度：直接决定 KV Cache 占用，Mac 上按内存调整
MAX_MODEL_LEN="${MAX_MODEL_LEN:-8192}"

BASE_URL="http://${HOST}:${PORT}"

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="${LOG_DIR:-$PROJECT_ROOT/logs}"
LOG_FILE="${LOG_FILE:-$LOG_DIR/serve.log}"
PID_FILE="${PID_FILE:-$LOG_DIR/serve.pid}"

# 本地回环不走代理，否则 curl / openai SDK 会把 127.0.0.1 也丢给 socks 代理
export no_proxy="${no_proxy:-localhost,127.0.0.1,::1}"
export NO_PROXY="$no_proxy"
