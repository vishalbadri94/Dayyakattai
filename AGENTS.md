# Daayakattai project workflow

Build a family game that grandparents can enter by tapping an invitation. Keep normal menus for organisers and regular players.

Read `docs/game_brief.md` for rules and `docs/game_delivery.md` for priorities and acceptance checks. Existing implementation evidence is in `docs/redesign_review.md` and `docs/player_identity_and_invitations.md`.

## Completion checks
- Distinguish implemented, automated-test verified, browser verified, physical-device verified, and not implemented. Never report simulated room/voice behaviour as live multiplayer.
- For gameplay changes, run relevant rules/movement tests. Preserve legal banked moves and mandatory bonus rolls during automatic progression.
- For visible changes, launch the affected flow, inspect it, and retain screenshots in `docs/captures`. Include a phone layout and enlarged text when layout changes. A screenshot's existence alone is not visual approval.
- Use the project grandparent-accessibility skill for UI changes; use flutter-custom-painter for board/dice painting and agora-rtc-lifecycle for RTC lifecycle changes.
- For networking, validate invitations and moves on the server; URL player IDs/names are not authorization. Verify using two independent clients and include reconnect testing before calling online play complete.
- Use `scripts/check_game.ps1` for the selected regression suite. `-BuildWeb` adds a release build; `-Browser` exercises invitations against the locally served release. Browser checks require a current build and the preview server.
- Track open defects and tasks in `docs/issues.md` and log every milestone commit/push/PR in `docs/push_log.md`. Commit and push changes on descriptive feature branches as Pull Requests against `main` (avoid pushing directly to `main`) so changes stay tracked and reviewable.
- Follow `.agents/rules/deepseek-routing.md`: delegate simpler non-UI tasks to DeepSeek (`deepseek-flash`) via `scripts/deepseek_task_runner.py --once`; handle complex tasks, UI/graphics, verification, and reviews on the Antigravity Orchestrator using powerful models (Gemini Neon, Claude Opus, etc., monitoring quota limits regularly).
- Preserve unrelated working-tree changes. Whenever a PR is created or updated, use the independent `pr-reviewer` subagent (`.agents/plugins/pr-reviewer/`) to audit diffs, run `scripts/check_game.ps1`, inspect changed captures, push minimal fixes to the PR branch if needed, post its GitHub review/approval, and present a full Pre-Merge Verification Summary for explicit user confirmation before merging into `main`.

These are lightweight project practices, not an installation of Claude Code Game Studios. Do not introduce its permission hooks, command names, or agent hierarchy implicitly.
