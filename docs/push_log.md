# Push & Commit Log

Track every milestone commit and push to `origin/main` here.

| Date | Branch | Commit | Summary | Verification | Issues | Push Status |
|---|---|---|---|---|---|---|
| 2026-08-31 | `main` | `6e0bd3d` | Engine & Visuals: Converted geometry to 15×15 Chaupat layout (6-cell arms, 56 track positions) | Pre-baseline commit (see Git history) | — | Pushed (`origin/main`) |
| 2026-12-31 | `main` | `45e2058` | Baseline cleanup: commit UI redesign, confirmed rules, brass dice audio, persistent identity/invitations, web target, QA suite, `.gitignore` updates, `docs/issues.md`, and `docs/push_log.md`; removed dead `.bak`, unused `dice_sound_*`, debug captures, and scratch Dart snippets | `scripts/check_game.ps1` (analyzer + 17 regression test suites) | Created `ISS-001`–`ISS-016` | Pushed (`origin/main`) |
| 2026-12-31 | `main` | *(milestone commit)* | Game-first HUD redesign & stale turn-highlight fix (`ISS-006`, `ISS-007`); Chess & Ludo inspired visuals, `ui.Picture` static board cache, 3D pawns, tactical cues, game feel, and 4 procedural event SFX WAVs (`ISS-005`, `ISS-009`); installed 4 gamedev skills (`game-visuals`, `game-ui-ux`, `game-feel`, `audio-design`); configured DeepSeek (`deepseek-flash`) simple non-UI task delegation + Orchestrator routing (`.agents/rules/deepseek-routing.md`, `scripts/deepseek_model_config.py`, `scripts/deepseek_task_runner.py`) | `scripts/check_game.ps1` (analyzer + full regression suite, 104/104 tests) + high-res inspection of `docs/captures/redesign_game_{320,412,413,1440}.png` & `redesign_midgame_412.png` (browser/physical-device checks still pending) | Fixed `ISS-007`; progressed `ISS-005`, `ISS-006`, `ISS-009` | Pushed (`origin/main`) |
