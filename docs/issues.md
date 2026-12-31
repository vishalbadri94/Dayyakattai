# Daayakattai — Open Issues Tracker

Last updated: 2026-12-31

Central backlog of known defects, quality gaps, missing features, and security items. Update issue status here whenever a fix is implemented and verified, and link the commit in [push_log.md](push_log.md).

## Summary

| Priority | Open | Focus |
|---|---:|---|
| P0 | 4 | Real online multiplayer, server-validated invitations, mobile/HTTPS targets, live voice |
| P1 | 6 | Graphics quality, compact roll-sticks layout, turn-highlight bug, performance, audio/haptics, device playtest |
| P2 | 6 | Team rules decision, save/resume, board refactor, NPC AI, outdated docs/clutter, Git token security |

---

## P0 — Core Online Family Play Blockers

### ISS-001 — No real multiplayer backend / authoritative game server
- **Status:** Open
- **Area:** Networking / Backend
- **Location:** `daayakattai_app/lib/services/daayakattai_rtm_service.dart`
- **Problem:** `DaayakattaiRtmService` is a local echo stub (`Future.delayed(50ms)`). There is no remote room service, authoritative dice/move validation, seat reservation, duplicate/stale action rejection, or reconnect state synchronization.
- **Acceptance criteria:** Two independent clients join one room; server validates invitations, dice rolls, turns, legal moves, and victory; duplicate/stale actions are rejected; disconnect + reconnect restores authoritative state.

### ISS-002 — Personal invitation links stop at local identity "ready" screen
- **Status:** Open
- **Area:** Invitations / Auth
- **Location:** `daayakattai_app/lib/screens/invitation_entry_screen.dart`, `daayakattai_app/lib/services/game_invitation.dart`
- **Problem:** Local identity persistence and URL parsing work, but entry stops at a screen stating live play is unavailable. URL `player=` and `name=` parameters are unverified identifiers, not server-authorized seat tokens.
- **Acceptance criteria:** Server validates a scoped invitation token; first-time guest name is remembered; returning player identity is preserved; valid link lands directly at the assigned live seat; invalid/expired links show a clear recovery path.

### ISS-003 — Missing native mobile targets and hosted HTTPS deep-link routing
- **Status:** Open
- **Area:** Distribution / Deep Links
- **Location:** `daayakattai_app/` (currently only `web/` target exists; no `android/` or `ios/` directories)
- **Problem:** No Android/iOS build targets exist, no public HTTPS origin serves `/join` routes with SPA fallback rewrites, and Android App Links / iOS Universal Links domain associations are not configured.
- **Acceptance criteria:** Public HTTPS link opens from another network with refresh/deep-route support; Android and iOS builds handle cold and warm app-link entry on physical devices.

### ISS-004 — Agora voice/video runs in placeholder mode
- **Status:** Open
- **Area:** RTC / Voice
- **Location:** `daayakattai_app/lib/agora_video_header.dart`
- **Problem:** `appId` defaults to empty, there is no secure token server, and live multi-device audio, permission denial, interruption recovery, and background cleanup have not been verified.
- **Acceptance criteria:** Two real devices hear each other during play using server-issued tokens; mic grant/deny, mute, leave, call interruptions, and reconnect work without leaving background microphone active.

---

## P1 — Graphics Quality, Layout Space, Gameplay Bugs & Feel

### ISS-005 — Game graphics not yet at high-quality commercial standard
- **Status:** Open
- **Area:** Visual Design / Rendering
- **Location:** `daayakattai_app/lib/daayakattai_board.dart`, `docs/captures/four_player_midgame.png`
- **Problem:** Board surface, cells, nameplate boxes, and marble pawns look flat and utilitarian compared to commercial board games. Lacks on-board outer-path direction arrows, clear destination previews when selecting a banked roll, and a visible badge showing which pieces have unlocked *Vettu* (eligible for the inner track).
- **Acceptance criteria:** Richer board craftsmanship and piece styling that stays legible at phone size and 150% text scale; clear directional flow cues, destination preview highlights, and *Vettu*-unlocked piece markers verified by inspected screenshots.

### ISS-006 — Roll-sticks / dice UI occupies too much screen space
- **Status:** Open
- **Area:** Layout / Responsive UX
- **Location:** `daayakattai_app/lib/daayakattai_board.dart`, `daayakattai_app/lib/widgets/dice_animation_widget.dart`
- **Problem:** On phone layouts the dice stage plus large roll button/card below the board consume excessive vertical space (~30% of viewport height), shrinking the game board. On desktop/tablet the side panel also dedicates oversized space to the roll sticks and redundant label boxes.
- **Acceptance criteria:** Compact, space-efficient dice tray / inline roll control on both phone and desktop that keeps touch targets large (≥48 dp) and labels readable at 150% text while giving noticeably more viewport area to the board; verified across 320 px, 412 px, 768 px, and 1280 px+ captures.

### ISS-007 — Stale home-quadrant turn highlight bug
- **Status:** Open
- **Area:** Rendering Bug
- **Location:** `daayakattai_app/lib/daayakattai_board.dart` (`DaayakattaiBoardPainter.shouldRepaint`, lines ~677–684)
- **Problem:** In `docs/captures/four_player_turn_412.png`, the banner and gold nameplate indicate **Player 3's turn**, while the highlighted gold-bordered home quadrant is drawn on **Player 1 (top-left)**. `shouldRepaint` omits `game.currentPlayer.armIndex` / `currentPlayerIndex` and piece/bank state comparisons.
- **Acceptance criteria:** `shouldRepaint` accurately repaints whenever active player, team, piece positions, or highlight sets change; regression test and updated browser capture confirm banner, nameplate, and home quadrant always agree.

### ISS-008 — Cold first-roll performance hitch (649.8 ms)
- **Status:** Open
- **Area:** Performance
- **Location:** `docs/four_player_validation.md` (`docs/qa/four_player_browser.json`)
- **Problem:** Normal-speed Chrome sampling at 412 px recorded a **649.8 ms** max frame interval on the cold first roll (and 66.4 ms max on warm second roll). Root cause is unprofiled (likely first-use shader compilation, audio asset decode, font rasterization, or painter repaint cost).
- **Acceptance criteria:** Profile and eliminate the cold-roll spike so target hardware and browser samples stay smooth; document before/after timings without concurrent build load.

### ISS-009 — Thin audio & zero haptic feedback
- **Status:** Open
- **Area:** Audio / Game Feel
- **Location:** `daayakattai_app/lib/daayakattai_board.dart`, `daayakattai_app/assets/audio/`
- **Problem:** Zero `HapticFeedback` calls exist in `daayakattai_board.dart`. Only two synthetic sound clips (`brass_toss.wav`, `piece_tap.wav`) are bundled; capture (*Vettu*), bonus roll (`1/5/6/12`), safe cell (*Malai*), and victory SFX are missing.
- **Acceptance criteria:** Distinct, subtle SFX for key game events plus respectful haptic feedback on supported devices, gated by existing sound/preference settings.

### ISS-010 — No physical-device or senior/grandparent playtest yet
- **Status:** Open
- **Area:** Verification / Accessibility
- **Location:** `docs/game_delivery.md`
- **Problem:** All verification so far is automated widget tests and headless Chrome. No real Android/iOS touch, speaker, battery, frame-pacing, or independent older-player usability testing has been performed.
- **Acceptance criteria:** Older player independently opens an invitation link and completes a game on a physical phone; physical audio, touch targets, readability, and turn recognition are reviewed and recorded.

---

## P2 — Rules, Features, Code Health & Security

### ISS-011 — Unresolved team piece-allocation rule
- **Status:** Open
- **Area:** Product / Rules
- **Location:** `docs/game_brief.md`
- **Problem:** Setup offers 4 or 6 pieces, currently allocated *per player*. Whether team play should instead use a shared per-team piece total needs a product decision before modifying the engine.
- **Acceptance criteria:** Explicit decision recorded in `docs/game_brief.md`; engine and setup UI updated (with tests) if changed.

### ISS-012 — No mid-match save/resume persistence for local games
- **Status:** Open
- **Area:** Local Play QoL
- **Location:** `daayakattai_app/lib/services/daayakattai_storage_service.dart`
- **Problem:** Refreshing or closing the app loses an in-progress local match.
- **Acceptance criteria:** Active local match state is persisted after each action and can be resumed or discarded from the menu.

### ISS-013 — Monolithic `daayakattai_board.dart` (2,358 lines / 88 KB)
- **Status:** Open
- **Area:** Maintainability
- **Location:** `daayakattai_app/lib/daayakattai_board.dart`
- **Problem:** Painting, board geometry, animation controllers, audio triggers, layout chrome, and turn orchestration all live in one 2,358-line file, increasing bug risk (such as `ISS-007`) and slowing visual polish.
- **Acceptance criteria:** Extract painter, geometry, compact dice/HUD widgets, and turn controller into focused modules while keeping all regression tests green.

### ISS-014 — Basic single-ply heuristic NPC AI
- **Status:** Open
- **Area:** Gameplay AI
- **Location:** `daayakattai_app/lib/services/npc_player_service.dart`
- **Problem:** Computer players use simple single-turn heuristics without lookahead, *Jodu* blocking awareness, or team coordination.
- **Acceptance criteria:** Improve hard difficulty with threat/safety evaluation and basic team coordination; validate win-rate progression across simulated matches.

### ISS-015 — Outdated documentation & legacy script clutter
- **Status:** Open
- **Area:** Docs / Repo Hygiene
- **Location:** `README.md`, `docs/next_steps.md`, `scripts/deepseek_*.py`, older recordings in `docs/captures/`
- **Problem:** `README.md` and `docs/next_steps.md` still describe the old maroon/silk-weave theme, 3-strike forfeit rule, and superseded roadmap. Roughly 65 tracked/untracked `scripts/deepseek_*.py` one-off generator scripts and older Sep/Oct captures add noise.
- **Acceptance criteria:** Refresh `README.md` to match current architecture and confirmed rules; archive or remove obsolete scripts and stale captures with user approval.

### ISS-016 — Plaintext GitHub PAT in local Git `origin` remote URL
- **Status:** Open
- **Area:** Security
- **Location:** Local `.git/config` (`remote.origin.url`)
- **Problem:** The configured `origin` remote URL embeds a plaintext GitHub personal access token (`ghp_...`).
- **Acceptance criteria:** Revoke/rotate the exposed token on GitHub and replace `remote.origin.url` with clean HTTPS (via Git Credential Manager) or SSH.
