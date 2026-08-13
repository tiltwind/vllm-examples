"""最小吞吐测试：并发发若干请求，统计 TTFT 与生成速度（token/s）。

依赖：pip install openai
运行：python examples/benchmark.py --concurrency 4 --max-tokens 128
"""

import argparse
import os
import statistics
import time
from concurrent.futures import ThreadPoolExecutor

from openai import OpenAI

BASE_URL = os.getenv("BASE_URL", "http://127.0.0.1:8000") + "/v1"
MODEL = os.getenv("SERVED_NAME", "qwen3.5-0.8b")

client = OpenAI(base_url=BASE_URL, api_key=os.getenv("OPENAI_API_KEY", "EMPTY"))


def one_request(prompt: str, max_tokens: int) -> tuple[float, float, int]:
    """返回 (TTFT 秒, 总耗时秒, 输出 token 数)。"""
    start = time.perf_counter()
    ttft = None
    tokens = 0
    stream = client.chat.completions.create(
        model=MODEL,
        messages=[{"role": "user", "content": prompt}],
        max_tokens=max_tokens,
        temperature=0.7,
        stream=True,
    )
    for chunk in stream:
        if chunk.choices and chunk.choices[0].delta.content:
            if ttft is None:
                ttft = time.perf_counter() - start
            tokens += 1
    total = time.perf_counter() - start
    return (ttft or total), total, tokens


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--concurrency", type=int, default=4)
    parser.add_argument("--max-tokens", type=int, default=128)
    args = parser.parse_args()

    prompts = [f"请介绍第 {i + 1} 个你知道的编程语言，200 字以内。" for i in range(args.concurrency)]

    wall_start = time.perf_counter()
    with ThreadPoolExecutor(max_workers=args.concurrency) as pool:
        results = list(pool.map(lambda p: one_request(p, args.max_tokens), prompts))
    wall = time.perf_counter() - wall_start

    ttfts = [r[0] for r in results]
    total_tokens = sum(r[2] for r in results)

    print(f"并发数        : {args.concurrency}")
    print(f"总墙钟耗时    : {wall:.2f} s")
    print(f"TTFT 中位数   : {statistics.median(ttfts) * 1000:.0f} ms")
    print(f"输出 token 总数: {total_tokens}")
    print(f"整体吞吐      : {total_tokens / wall:.1f} token/s")
    print(f"单请求平均    : {total_tokens / len(results) / statistics.mean(r[1] for r in results):.1f} token/s")


if __name__ == "__main__":
    main()
