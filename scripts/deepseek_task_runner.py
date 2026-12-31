"""
DeepSeek V4 Task Runner — Manifest & Orchestrator One-Shot Mode
================================================================
Routes simple tasks to deepseek-flash and complex non-UI tasks to
deepseek-v4-pro (with automatic fallback to deepseek-flash thinking mode).

Manifest mode (legacy tasks.json workflow):
  python scripts/deepseek_task_runner.py                 # run all pending tasks
  python scripts/deepseek_task_runner.py --id phase2     # run specific task
  python scripts/deepseek_task_runner.py --list          # list all tasks

Orchestrator one-shot mode (does not modify tasks.json):
  python scripts/deepseek_task_runner.py --once --type simple --prompt "..." \
      [--context file1 file2] [--output rel/path.dart] [--lang dart|none] [--dry-run]
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys

import requests

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

from deepseek_model_config import (  # noqa: E402
    MODEL_MAP,
    ROOT_DIR,
    fallback_chain,
    get_deepseek_key,
    log_usage,
)

TASKS_FILE = os.path.join(ROOT_DIR, "scripts", "tasks.json")
APP_DIR = os.path.join(ROOT_DIR, "daayakattai_app")
DEEPSEEK_ENDPOINT = "https://api.deepseek.com/v1/chat/completions"
MAX_CONTEXT_CHARS = 12_000


def load_tasks() -> list[dict]:
    if not os.path.exists(TASKS_FILE):
        return []
    with open(TASKS_FILE, encoding="utf-8") as f:
        return json.load(f)


def save_tasks(tasks: list[dict]) -> None:
    with open(TASKS_FILE, "w", encoding="utf-8") as f:
        json.dump(tasks, f, indent=2)


def extract_code(text: str, lang: str = "dart") -> str | None:
    if lang.lower() == "none":
        return text
    pattern = rf"```{re.escape(lang)}\s*\r?\n(.*?)\r?\n```"
    m = re.search(pattern, text, re.DOTALL | re.IGNORECASE)
    if m:
        return m.group(1)
    m = re.search(r"```[a-zA-Z0-9_-]*\s*\r?\n(.*?)\r?\n```", text, re.DOTALL)
    if m:
        return m.group(1)
    return None


def resolve_context_path(raw_path: str) -> str | None:
    candidates = [
        raw_path if os.path.isabs(raw_path) else os.path.join(ROOT_DIR, raw_path),
        os.path.join(APP_DIR, raw_path),
    ]
    for path in candidates:
        if os.path.isfile(path):
            return path
    return None


def build_context(context_files: list[str]) -> tuple[str, list[tuple[str, int]]]:
    parts: list[str] = []
    stats: list[tuple[str, int]] = []
    for raw in context_files:
        resolved = resolve_context_path(raw)
        if not resolved:
            print(f"  [WARN] Context file not found: {raw}")
            continue
        with open(resolved, encoding="utf-8", errors="replace") as f:
            content = f.read(MAX_CONTEXT_CHARS)
        rel = os.path.relpath(resolved, ROOT_DIR)
        parts.append(f"\n\n--- {rel} ---\n{content}")
        stats.append((rel, len(content)))
    return "".join(parts), stats


def call_deepseek(
    api_key: str,
    task_type: str,
    system_prompt: str,
    user_prompt: str,
    action: str,
    max_tokens: int = 8000,
) -> tuple[str, str]:
    """Call DeepSeek chat completions using the fallback chain. Returns (model, text)."""
    headers = {
        "Authorization": f"Bearer {api_key}",
        "Content-Type": "application/json",
    }
    chain = fallback_chain(task_type)
    last_error: Exception | None = None

    for attempt in chain:
        model = str(attempt["model"])
        thinking = bool(attempt["thinking"])
        payload: dict[str, object] = {
            "model": model,
            "messages": [
                {"role": "system", "content": system_prompt},
                {"role": "user", "content": user_prompt},
            ],
            "max_tokens": max_tokens,
        }
        if thinking:
            payload["thinking"] = {"type": "enabled"}
        else:
            payload["thinking"] = {"type": "disabled"}
            payload["temperature"] = 0.1

        label = f"{model}{'(thinking)' if thinking else ''}"
        print(f"  [DeepSeek] Calling {label}...")
        try:
            resp = requests.post(
                DEEPSEEK_ENDPOINT, headers=headers, json=payload, timeout=180
            )
            if resp.status_code != 200:
                raise RuntimeError(f"HTTP {resp.status_code}: {resp.text[:300]}")
            data = resp.json()
            usage = data.get("usage") or {}
            in_tok = int(usage.get("prompt_tokens", 0))
            out_tok = int(usage.get("completion_tokens", 0))
            log_usage(model, in_tok, out_tok, action=action)
            content = data["choices"][0]["message"]["content"]
            return label, content
        except Exception as exc:  # noqa: BLE001
            last_error = exc
            print(f"  [WARN] {label} failed: {exc}")

    raise RuntimeError(f"All DeepSeek attempts failed for '{task_type}': {last_error}")


def load_task_prompt(task: dict) -> str | None:
    if "prompt" in task:
        return task["prompt"]
    prompt_path = os.path.join(ROOT_DIR, task.get("prompt_file", ""))
    if prompt_path and os.path.isfile(prompt_path):
        with open(prompt_path, encoding="utf-8") as f:
            return f.read()
    return None


def run_once(args: argparse.Namespace) -> int:
    if args.prompt:
        prompt = args.prompt
    elif args.prompt_file:
        p_path = (
            args.prompt_file
            if os.path.isabs(args.prompt_file)
            else os.path.join(ROOT_DIR, args.prompt_file)
        )
        with open(p_path, encoding="utf-8") as f:
            prompt = f.read()
    else:
        print("ERROR: --once requires --prompt or --prompt-file.", file=sys.stderr)
        return 2

    context_text, context_stats = build_context(args.context or [])
    full_prompt = prompt + ("\n\nContext files:" + context_text if context_text else "")
    chain = fallback_chain(args.type)

    if args.dry_run:
        desc = " -> ".join(
            f"{c['model']}{'(thinking)' if c['thinking'] else ''}" for c in chain
        )
        print(f"DRY RUN — task_type={args.type}")
        print(f"  Model chain : {desc}")
        print(f"  Language    : {args.lang}")
        print(f"  Output      : {args.output or '<stdout>'}")
        print(f"  Prompt chars: {len(prompt)}")
        if context_stats:
            for rel, size in context_stats:
                print(f"  Context     : {rel} ({size} chars)")
        else:
            print("  Context     : none")
        return 0

    api_key = get_deepseek_key()
    if not api_key:
        print(
            "ERROR: DeepSeek API key not found. Set DEEPSEEK_API_KEY or create 'deepseek api'.",
            file=sys.stderr,
        )
        return 1

    if args.lang.lower() == "none":
        system_prompt = (
            "You are a concise, precise software engineering assistant for the Daayakattai "
            "Flutter/Dart project. Respond directly without unnecessary filler."
        )
    else:
        system_prompt = (
            f"You are a Flutter/Dart and backend engineering expert for the Daayakattai project. "
            f"Output the requested code inside a single ```{args.lang} code block."
        )

    action = args.action or f"ONCE_{args.type.upper()}"
    used_model, output = call_deepseek(
        api_key=api_key,
        task_type=args.type,
        system_prompt=system_prompt,
        user_prompt=full_prompt,
        action=action,
        max_tokens=args.max_tokens,
    )
    print(f"  [OK] Responded via {used_model}")

    if args.output:
        out_path = (
            args.output
            if os.path.isabs(args.output)
            else os.path.join(ROOT_DIR, args.output)
        )
        os.makedirs(os.path.dirname(out_path), exist_ok=True)
        extracted = extract_code(output, args.lang)
        if extracted is None:
            raw_path = out_path + ".deepseek_raw.txt"
            with open(raw_path, "w", encoding="utf-8") as f:
                f.write(output)
            print(f"  [FAIL] Could not extract ```{args.lang} block; saved raw: {raw_path}")
            return 1
        with open(out_path, "w", encoding="utf-8") as f:
            f.write(extracted)
        print(f"  [OK] Written: {out_path}")
    else:
        result = extract_code(output, args.lang) if args.lang.lower() != "none" else output
        print("\n--- DEEPSEEK OUTPUT ---")
        print(result if result is not None else output)
    return 0


def execute_manifest_task(api_key: str, task: dict) -> bool:
    task_type = task.get("type", "patch")
    prompt = load_task_prompt(task)
    if not prompt:
        print(f"  [SKIP] No prompt for task: {task['id']}")
        return False

    output_rel = task.get("output_file", "")
    output_path = os.path.join(APP_DIR, output_rel) if output_rel else None
    context_text, _ = build_context(task.get("context_files", []))
    full_prompt = prompt + ("\n\nContext files:" + context_text if context_text else "")
    code_lang = task.get("code_language", "dart")

    system_prompt = (
        f"You are a Flutter/Dart expert. Output code in a ```{code_lang} code block."
    )
    _, output = call_deepseek(
        api_key=api_key,
        task_type=task_type,
        system_prompt=system_prompt,
        user_prompt=full_prompt,
        action=f"MANIFEST_{task['id']}",
    )
    code = extract_code(output, code_lang)

    if code and output_path:
        os.makedirs(os.path.dirname(output_path), exist_ok=True)
        with open(output_path, "w", encoding="utf-8") as f:
            f.write(code)
        print(f"  [OK] Written: {output_path}")
        return True
    if output_path:
        raw_path = output_path + ".deepseek_raw.txt"
        with open(raw_path, "w", encoding="utf-8") as f:
            f.write(output)
        print(f"  [FAIL] Could not extract code for {task['id']}; saved raw: {raw_path}")
        return False

    print(f"  [OUTPUT] {output[:500]}")
    return True


def main() -> int:
    parser = argparse.ArgumentParser(
        description="DeepSeek V4 task runner (manifest & Orchestrator one-shot modes)."
    )
    # Manifest flags
    parser.add_argument("--id", help="Run specific manifest task by ID")
    parser.add_argument("--list", action="store_true", help="List all manifest tasks")
    parser.add_argument("--no-autofix", action="store_true", help="Skip autofix after tasks")
    parser.add_argument("--phase", help="Run all manifest tasks in a phase prefix e.g. '2.1'")
    # One-shot Orchestrator flags
    parser.add_argument("--once", action="store_true", help="Run a single ad-hoc task")
    parser.add_argument(
        "--type",
        default="simple",
        choices=sorted(MODEL_MAP.keys()),
        help="Task type controlling DeepSeek V4 model routing",
    )
    parser.add_argument("--prompt", help="Inline prompt for --once mode")
    parser.add_argument("--prompt-file", help="Path to prompt file for --once mode")
    parser.add_argument(
        "--context",
        nargs="*",
        default=[],
        help="Context file paths (relative to repo root or daayakattai_app/)",
    )
    parser.add_argument("--output", help="Optional output file path relative to repo root")
    parser.add_argument(
        "--lang",
        default="dart",
        help="Code fence language to extract (use 'none' for raw text output)",
    )
    parser.add_argument("--action", help="Custom label recorded in usage logs")
    parser.add_argument("--max-tokens", type=int, default=8000, help="Max completion tokens")
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Print selected model chain and context sizes without calling the API",
    )
    args = parser.parse_args()

    if args.once:
        return run_once(args)

    tasks = load_tasks()
    if args.list:
        print(f"{'ID':<30} {'Phase':<8} {'Type':<14} {'Done':<6}")
        print("-" * 65)
        for t in tasks:
            done = "[x]" if t.get("done") else "[ ]"
            print(f"{t['id']:<30} {t.get('phase', ''):<8} {t.get('type', ''):<14} {done}")
        return 0

    api_key = get_deepseek_key()
    if not api_key:
        print(
            "ERROR: DeepSeek API key not found. Set DEEPSEEK_API_KEY or create 'deepseek api'.",
            file=sys.stderr,
        )
        return 1

    pending = [t for t in tasks if not t.get("done", False)]
    if args.id:
        pending = [t for t in pending if t["id"] == args.id]
    if args.phase:
        pending = [t for t in pending if t.get("phase", "").startswith(args.phase)]

    if not pending:
        print("No pending tasks to run.")
        return 0

    print(f"Running {len(pending)} task(s)...")
    completed: list[str] = []
    for task in pending:
        print(f"\n[Task] {task['id']} - {task.get('description', '')}")
        if execute_manifest_task(api_key, task):
            task["done"] = True
            completed.append(task["id"])
            save_tasks(tasks)

    print(f"\n{len(completed)}/{len(pending)} tasks completed: {completed}")

    if not args.no_autofix and completed:
        print("\nRunning DeepSeek autofix loop on results...")
        subprocess.run(
            [
                sys.executable,
                os.path.join(ROOT_DIR, "scripts", "deepseek_autofix.py"),
                "--max-iterations",
                "3",
            ],
            cwd=ROOT_DIR,
            check=False,
        )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
