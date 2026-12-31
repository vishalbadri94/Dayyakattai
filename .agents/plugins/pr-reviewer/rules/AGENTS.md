# Pull Request Review Gate

Before merging any Pull Request into `main`, invoke the independent `pr-reviewer` subagent (`.agents/plugins/pr-reviewer/`) to:
1. Audit the PR diff for defects, secrets/hygiene, and `AGENTS.md` / project skill compliance.
2. Independently run `.\scripts\check_game.ps1` on the exact PR head commit and verify all tests pass.
3. Inspect any added or modified screenshots under `docs/captures/` at high resolution.
4. Post its verdict (`APPROVED` or `CHANGES REQUESTED`) as a GitHub PR review.

Do not merge a PR that has not passed this independent review. If changes are requested, fix them on the feature branch and re-run `pr-reviewer` against the updated commit SHA.
