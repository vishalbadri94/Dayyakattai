# Orchestrator & DeepSeek Task Routing Rules

Use this hybrid workflow to save cost on simple routine non-UI tasks while keeping complex engineering, UI/graphics craft, and verification on the Orchestrator's strongest available models.

> **Important:** Antigravity's built-in `invoke_subagent` only accepts Antigravity-hosted models. Simple non-UI delegation to DeepSeek runs through `scripts/deepseek_task_runner.py --once ...`, which reads the local gitignored `deepseek api` key file (or `DEEPSEEK_API_KEY`).

## Model Assignment Matrix

| Task Category | Owner / Model | Examples | Runner `--type` |
|---|---|---|---|
| **Simpler Non-UI Tasks** | **DeepSeek (`deepseek-flash`)** | Routine boilerplate, small targeted non-UI patches, helper scripts (e.g., audio synthesis, telemetry utilities), serialization/codecs, docs updates, regex/text transforms, simple unit-test scaffolding | `simple`, `patch`, `transform`, `docs`, `boilerplate` |
| **Complex Tasks & ALL UI / Graphics / Verification** | **Antigravity Orchestrator (powerful models: Gemini Neon, Claude Opus, Gemini Carbon, etc.)** | Complex game-engine rules, authoritative multiplayer backend & security, NPC/AI strategy, architectural refactors, ALL UI/UX layout, `CustomPainter` visuals, game-feel/animations, screenshot visual review, browser QA, `scripts/check_game.ps1`, Git commits/pushes | *(keep on Orchestrator)* |
| **Explicit Non-UI Backup Only** | `deepseek-v4-pro` (fallback: `deepseek-flash` thinking) | Only when explicitly requested by the user for a non-UI task | `complex`, `logic`, `backend`, `ai`, `test`, `architecture`, `full_file`, `audit` |

## Quota & Limit Awareness
- Prefer the strongest available Orchestrator model (Gemini Neon, Claude Opus, Gemini Carbon, etc.) for complex tasks, UI/graphics, and architectural decisions.
- Respect and watch plan quota/rate limits regularly. If a model approaches or hits a quota/capacity limit, report which model hit the limit and ask/switch cleanly rather than silently downgrading task quality.

## Orchestrator One-Shot Invocation (DeepSeek Flash)

Run from the repository root (`c:\Users\visha\Desktop\Dayyakattai`):

```powershell
.\venv\Scripts\python.exe scripts/deepseek_task_runner.py --once --type simple --prompt "<instruction>" [--context <file1> <file2>] [--output <rel_path>] [--lang dart|python|none]
```

## Mandatory Guardrails
- **Always review & verify:** Inspect DeepSeek's output/diff and run relevant checks (`flutter analyze`, tests, or `scripts/check_game.ps1`) before reporting completion or committing.
- **Usage logging:** Every API call automatically appends token counts and estimated cost to `docs/api_usage_log.md` and `logs/build_log.jsonl`.
- **No secrets in prompts:** Never pass `deepseek api`, `.env`, tokens, credentials, or `.git/config` contents in `--prompt` or `--context`.
- **Honest reporting:** Never claim a task ran on DeepSeek unless `scripts/deepseek_task_runner.py` executed and logged the response.
