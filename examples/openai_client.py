"""用 OpenAI 官方 SDK 调用本地 vLLM 服务（非流式 + 流式）。

依赖：pip install openai
运行：python examples/openai_client.py
"""

import os

from openai import OpenAI

BASE_URL = os.getenv("BASE_URL", "http://127.0.0.1:8000") + "/v1"
MODEL = os.getenv("SERVED_NAME", "qwen3.5-0.8b")

# vLLM 默认不校验 key，但 SDK 要求非空；服务端加了 --api-key 时改成对应值
client = OpenAI(base_url=BASE_URL, api_key=os.getenv("OPENAI_API_KEY", "EMPTY"))


def chat_once() -> None:
    resp = client.chat.completions.create(
        model=MODEL,
        messages=[
            {"role": "system", "content": "你是一个简洁的中文助手。"},
            {"role": "user", "content": "用一句话解释 PagedAttention。"},
        ],
        max_tokens=256,
        temperature=0.7,
        top_p=0.8,
        extra_body={"top_k": 20},  # top_k 不是 OpenAI 标准字段，需走 extra_body
    )
    print("[非流式]", resp.choices[0].message.content)
    print("[用量]", resp.usage)


def chat_stream() -> None:
    stream = client.chat.completions.create(
        model=MODEL,
        messages=[{"role": "user", "content": "写一句关于 Apple Silicon 的话。"}],
        max_tokens=128,
        stream=True,
    )
    print("[流式] ", end="", flush=True)
    for chunk in stream:
        delta = chunk.choices[0].delta.content
        if delta:
            print(delta, end="", flush=True)
    print()


if __name__ == "__main__":
    print("模型列表：", [m.id for m in client.models.list().data])
    chat_once()
    chat_stream()
