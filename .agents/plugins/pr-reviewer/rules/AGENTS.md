# Pull Request Review & User Verification Gate

Whenever a Pull Request is created or updated targeting `main`, invoke the independent `pr-reviewer` subagent (`.agents/plugins/pr-reviewer/`) to:
1. Audit the PR diff for defects, secrets/hygiene, and `AGENTS.md` / project skill compliance.
2. Independently run `.\scripts\check_game.ps1` on the exact PR head commit and inspect any added or modified screenshots under `docs/captures/` at high resolution.
3. Apply and push minimal targeted fixes to the PR branch when blocking defects, test/analyzer failures, or doc/hygiene gaps are found (re-running checks afterwards).
4. Post its verdict (`APPROVED` or `CHANGES REQUESTED`) as a GitHub PR review (using `--body-file` or `gh api --input -` on Windows so multi-line bodies are never truncated).
5. Return a complete **Pre-Merge Verification Summary** to the user for explicit verification and confirmation **before** merging into `main`.

Never merge a PR without both (a) an `APPROVED` independent review on the exact final head commit and (b) explicit user confirmation after reviewing the full summary.
