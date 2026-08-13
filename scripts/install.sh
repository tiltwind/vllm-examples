#!/usr/bin/env bash
# 在 Apple Silicon Mac 上安装 vLLM + vllm-metal 插件。
# 官方安装脚本会创建 ~/.venv-vllm-metal，内含 arm64 Python 3.12、vLLM core、vllm-metal。

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

if [[ "$(uname -s)" != "Darwin" || "$(uname -m)" != "arm64" ]]; then
  echo "错误：vllm-metal 只支持 Apple Silicon（arm64）macOS，当前为 $(uname -s)/$(uname -m)" >&2
  exit 1
fi

if [[ -d "$VENV" ]]; then
  echo "已存在虚拟环境：$VENV"
  echo "如需重装：rm -rf $VENV && $0"
else
  echo ">>> 安装 vllm-metal（约 3-6 GB 依赖，含 torch/mlx）"
  curl -fsSL https://raw.githubusercontent.com/vllm-project/vllm-metal/main/install.sh | bash
fi

# 走 SOCKS 代理时 httpx 需要 socksio，否则从 HuggingFace 拉模型会直接报 ImportError
if [[ -n "${all_proxy:-${ALL_PROXY:-}}" ]]; then
  echo ">>> 检测到 SOCKS 代理，补装 socksio"
  "$VENV/bin/python" -m pip install -q socksio
fi

echo ""
echo ">>> 版本信息"
"$VENV/bin/vllm" --version
"$VENV/bin/python" -c "import platform; print('python arch:', platform.machine())"
echo ""
echo "安装完成。下一步：./scripts/serve.sh"
