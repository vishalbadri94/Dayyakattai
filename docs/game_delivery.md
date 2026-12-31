# Delivery and review plan

## Adopted from the studio approach
Use a shared brief, explicit acceptance criteria, UX/accessibility review, retained visual evidence and honest completion states. These are original Flutter-specific project instructions inspired by https://github.com/Donchitos/Claude-Code-Game-Studios, not copied framework code. No upstream agents, hooks or skills are installed.

## Tool inventory
Already available: Flutter/Dart at C:/src/flutter/bin, Git (including Git Bash), Python, project venv with Playwright, Chrome, Node and Claude Code. No additional package or engine is needed for this workflow. The upstream Claude-specific hooks and slash commands do not automatically operate in Codex. Keep the existing Flutter engine.

## Ordered milestones
| Priority | Milestone | State | Acceptance evidence required |
|---|---|---|---|
| P0 | Real shared table | Not implemented | Two independent clients join one room; host config and seats agree; legal moves, dice, turns and victory agree; duplicate/stale actions rejected; reconnect restores state |
| P0 | Personal link to actual seat | Identity portion implemented | Server validates a scoped invitation; first-time name is remembered; returning identity preserved; invited client reaches its assigned live table; expired/invalid links offer recovery |
| P1 | Public and installed-app entry | Not configured | HTTPS link works on another network; browser refresh/deep route works; Android/iOS cold and warm app entry verified on devices with domain association |
| P1 | Family voice | Not configured | Two devices hear each other; microphone grant/deny, mute, leave, interruptions and reconnect work; tokens supplied securely; no unwanted background microphone |
| P1 | Visual and senior playtest | Partial: browser screenshots/tests exist | Inspect menu/setup/invitation/game/results on phone and tablet; 150% text; identify turn without colour; older player independently opens link and plays; physical audio and frame pacing reviewed |
| P2 | Repeatable release | Local check command added | Run analyzer, selected regressions, release build and browser flow; retain timestamped results; record untested device/network criteria before release |

Backend/provider selection is still open. This plan does not provision paid services or publish the app.

## Review a change
1. State the player-visible result and relevant acceptance criteria.
2. Review the changed logic, failure/recovery paths and impact on confirmed rules.
3. Run checks relevant to the change. Use the full selected regression suite at milestones.
4. For visible changes, launch and inspect screenshots; test narrow layout and enlarged text. Check labels, touch targets, contrast, turn recognition and dice/result separation.
5. Record evidence and unresolved criteria. Local tests cannot establish multi-device networking or physical usability.

## Commands
Run from the workspace root in PowerShell:

```powershell
.\scripts\check_game.ps1
.\scripts\check_game.ps1 -BuildWeb
# In another terminal, after building:
.\scripts\serve_game.ps1
# Against that current local release:
.\scripts\check_game.ps1 -Browser
```

The command stops on the first failed stage. Informational analyzer lints remain visible and advisory; errors and warnings fail. Reports go to docs/qa/game-check-<timestamp>.log and include the HEAD revision and working-tree status because this project has uncommitted work. Browser checks use isolated Chrome contexts, do not send messages, and update identity screenshots. Reports are local evidence, not automatic approval or a public deployment.

## Latest local gameplay evidence
See [four-player validation](four_player_validation.md): 102 passing checks, complete individual/team games with both piece counts, a complete Chrome match and separate normal-time samples. The cold first-roll hitch remains a performance finding. This does not change the unfinished multiplayer, voice or native-link milestones above.
