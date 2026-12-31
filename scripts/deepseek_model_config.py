"""
DeepSeek V4 Model Routing & Usage Logging for Dayyakattai.

Active DeepSeek API models (V4):
  deepseek-flash   = DeepSeek-V4.1-Flash : fast & low-cost for simple/routine tasks
                     (also supports thinking mode as fallback for complex tasks)
  deepseek-v4-pro  = DeepSeek-V4-Pro     : high-capability model for complex logic,
                     backend/protocol design, AI heuristics, tests, and audits

Pricing estimates below are placeholders based on legacy tiers until confirmed
on your DeepSeek billing dashboard.
"""

from __future__ import annotations

import json
import os
from datetime import datetime

ROOT_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KEY_FILE = os.path.join(ROOT_DIR, "deepseek api")
USAGE_LOG = os.path.join(ROOT_DIR, "docs", "api_usage_log.md")
BUILD_LOG = os.path.join(ROOT_DIR, "logs", "build_log.jsonl")

SIMPLE_MODEL = "deepseek-flash"
COMPLEX_MODEL = "deepseek-v4-pro"

MODEL_MAP: dict[str, str] = {
    # Fast / simple / routine tasks -> deepseek-flash
    "simple": SIMPLE_MODEL,
    "patch": SIMPLE_MODEL,
    "transform": SIMPLE_MODEL,
    "docs": SIMPLE_MODEL,
    "boilerplate": SIMPLE_MODEL,
    "ui": SIMPLE_MODEL,
    # Complex non-UI tasks -> deepseek-v4-pro
    "complex": COMPLEX_MODEL,
    "logic": COMPLEX_MODEL,
    "full_file": COMPLEX_MODEL,
    "test": COMPLEX_MODEL,
    "architecture": COMPLEX_MODEL,
    "backend": COMPLEX_MODEL,
    "ai": COMPLEX_MODEL,
    "audit": COMPLEX_MODEL,
}

# Approximate cost per 1M tokens (USD) for usage logging
PRICING_PER_M: dict[str, tuple[float, float]] = {
    SIMPLE_MODEL: (0.14, 0.28),
    COMPLEX_MODEL: (0.55, 2.19),
}


def get_deepseek_key() -> str | None:
    """Load DeepSeek API key from env var or gitignored 'deepseek api' file."""
    env_key = os.environ.get("DEEPSEEK_API_KEY")
    if env_key and env_key.strip():
        return env_key.strip()
    if os.path.exists(KEY_FILE):
        with open(KEY_FILE, "r", encoding="utf-8") as f:
            key = f.read().strip()
            return key or None
    return None


def select_model(task_type: str) -> str:
    """Return the primary DeepSeek V4 model for the given task type."""
    normalized = (task_type or "simple").strip().lower()
    model = MODEL_MAP.get(normalized, SIMPLE_MODEL)
    print(f"  [model] {normalized} -> {model}")
    return model


def fallback_chain(task_type: str) -> list[dict[str, object]]:
    """
    Return ordered attempt configs for a task type.
    Complex tasks try deepseek-v4-pro first, then deepseek-flash (thinking mode),
    then plain deepseek-flash if thinking parameter is rejected.
    """
    primary = select_model(task_type)
    if primary == COMPLEX_MODEL:
        return [
            {"model": COMPLEX_MODEL, "thinking": False},
            {"model": SIMPLE_MODEL, "thinking": True},
            {"model": SIMPLE_MODEL, "thinking": False},
        ]
    return [{"model": SIMPLE_MODEL, "thinking": False}]


def log_usage(
    model: str,
    input_tokens: int,
    output_tokens: int,
    action: str = "TASK_RUNNER",
    script_name: str = "deepseek_task_runner.py",
) -> None:
    """Append token usage to docs/api_usage_log.md and logs/build_log.jsonl."""
    in_rate, out_rate = PRICING_PER_M.get(model, (0.14, 0.28))
    cost = (input_tokens * in_rate + output_tokens * out_rate) / 1_000_000.0
    now = datetime.now().strftime("%Y-%m-%d %H:%M:%S")

    os.makedirs(os.path.dirname(USAGE_LOG), exist_ok=True)
    if not os.path.exists(USAGE_LOG):
        with open(USAGE_LOG, "w", encoding="utf-8") as f:
            f.write("# API Token Usage and Cost Log\n\n")
            f.write(
                "| Timestamp | API | Model | Input Tokens | Output Tokens | Estimated Cost ($) |\n"
            )
            f.write("| :--- | :--- | :--- | :--- | :--- | :--- |\n")
    with open(USAGE_LOG, "a", encoding="utf-8") as f:
        f.write(
            f"| {now} | DeepSeek | {model} | {input_tokens} | {output_tokens} | ${cost:.6f} |\n"
        )

    os.makedirs(os.path.dirname(BUILD_LOG), exist_ok=True)
    entry = {
        "timestamp": now,
        "phase": "DEEPSEEK_DELEGATION",
        "script": script_name,
        "action": action,
        "model": model,
        "input_tokens": input_tokens,
        "output_tokens": output_tokens,
        "estimated_cost_usd": round(cost, 6),
    }
    with open(BUILD_LOG, "a", encoding="utf-8") as f:
        f.write(json.dumps(entry) + "\n")


if __name__ == "__main__":
    print("DeepSeek V4 Model Routing Self-Test:")
    for sample in [
        "simple",
        "patch",
        "docs",
        "transform",
        "boilerplate",
        "complex",
        "logic",
        "backend",
        "ai",
        "test",
        "architecture",
        "audit",
    ]:
        chain = fallback_chain(sample)
        desc = " -> ".join(
            f"{c['model']}{'(thinking)' if c['thinking'] else ''}" for c in chain
        )
        print(f"    chain: {desc}")
