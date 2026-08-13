# vllm-examples

在 **Apple Silicon Mac** 上用 vLLM 部署本地大模型，启动 OpenAI 兼容 API 服务的可运行示例。

底层依赖 [vllm-metal](https://github.com/vllm-project/vllm-metal) —— vLLM 官方组织维护的 Apple Silicon 硬件插件，以 MLX 为计算后端，复用 vLLM 的调度器、PagedAttention 与 OpenAI 兼容 API。

配套笔记：[在 Mac 上用 vLLM 部署 Qwen 并提供 OpenAI 兼容服务](https://github.com/tiltwind/note-md/blob/master/ai/llm/vllm-mac-qwen-openai-server.md)

## 环境要求

- Apple Silicon Mac（M 系列，arm64），本示例在 M5 Pro / 48 GB / macOS 26.5 上验证
- 磁盘：venv 约 1.9 GB + 模型（Qwen3.5-0.8B 约 1.6 GB）
- 无需 Xcode 完整工具链，安装脚本拉取的是预编译 wheel

## 快速开始

```bash
# 1. 安装 vLLM + vllm-metal（创建 ~/.venv-vllm-metal）
./scripts/install.sh

# 2. 启动 OpenAI 兼容服务（后台，日志在 logs/serve.log）
./scripts/serve.sh

# 3. curl 验证：health / models / chat / completions / stream
./scripts/test_curl.sh

# 4. 停止
./scripts/stop.sh
```

## 目录结构

```
scripts/
  env.sh         公共配置（模型、端口、上下文长度），所有变量均可用环境变量覆盖
  install.sh     安装 vLLM core + vllm-metal 插件
  serve.sh       启动 OpenAI 兼容服务并轮询 /health 直到就绪
  stop.sh        按 pid 文件停止服务
  test_curl.sh   5 项 curl 验证
examples/
  openai_client.py  OpenAI 官方 SDK 调用（非流式 + 流式）
  benchmark.py      并发压测：TTFT 与 token/s
```

## 常用配置

所有配置集中在 `scripts/env.sh`，通过环境变量覆盖：

```bash
# 换模型（vllm-metal 支持矩阵里的任意条目）
MODEL=mlx-community/Qwen2.5-7B-Instruct-4bit SERVED_NAME=qwen2.5-7b ./scripts/serve.sh

# 换端口 / 扩上下文
PORT=8100 MAX_MODEL_LEN=32768 ./scripts/serve.sh

# 前台运行，直接看日志
FOREGROUND=1 ./scripts/serve.sh

# 开启工具调用（function calling）
ENABLE_TOOLS=1 ./scripts/serve.sh
```

## 实测数据

Qwen3.5-0.8B（bf16）/ M5 Pro 48 GB / `max-model-len=8192`：

| 并发 | TTFT 中位数 | 整体吞吐 |
|---|---|---|
| 1（首次请求，含预热） | 999 ms | 30.4 token/s |
| 1（预热后） | 145 ms | 82.6 token/s |
| 4 | 208 ms | 145.6 token/s |
| 8 | 484 ms | 197.5 token/s |

模型已缓存时，引擎初始化约 2 s。

## 已知问题

- **`ImportError: Using SOCKS proxy, but the 'socksio' package is not installed`**
  终端设了 `all_proxy=socks5://...` 时，huggingface_hub 用的 httpx 需要额外依赖：
  `~/.venv-vllm-metal/bin/pip install socksio`（`install.sh` 已自动处理）。
- **本地请求走了代理**：`env.sh` 已导出 `no_proxy=localhost,127.0.0.1,::1`。
- **`Found ulimit of 2048`**：`serve.sh` 启动前执行 `ulimit -n 8192`。
- **`objc[...]: Class AVFAudioReceiver is implemented in both ...`**：venv 里的 opencv 与 Homebrew ffmpeg 动态库重名，仅为告警，不影响推理。

## 参考

- [vllm-metal](https://github.com/vllm-project/vllm-metal) · [文档](https://docs.vllm.ai/projects/vllm-metal/en/latest/) · [支持模型矩阵](https://github.com/vllm-project/vllm-metal/blob/main/docs/supported_models.md)
- [vLLM OpenAI 兼容服务器文档](https://docs.vllm.ai/en/latest/serving/openai_compatible_server.html)
