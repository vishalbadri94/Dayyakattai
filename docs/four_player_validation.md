# Four-player full-game validation

Date: 2026-11-07. Scope: local pass-and-play, four independent players and four-player teams. Nothing was published. This does not establish remote multiplayer or network latency.

## Automated results

The selected regression suite passed 102 checks. Full native output, source revision and working-tree state are retained in `docs/qa/game-check-20261107-181353-454.log`. Analyzer errors/warnings: none; informational lints remain.

Twenty seeded engine games completed naturally: five seeds (7, 42, 2026, 9011, 31415), both 4/6-piece settings, individual/team modes. No debug setup was used for these full simulations. Separate fixtures cover specific regressions.

Four games also completed using the actual Flutter roll buttons, bank selection and coin taps. Every action checked the current-player banner, exactly one highlighted player home, rolling availability, legal-piece highlights, destinations and UI exceptions. Saved roll/1/12/capture/finish counts were compared with independently observed totals.

| Mode | Pieces per player | Rolls | Moves | Automatic bank passes | Individual finish order |
|---|---:|---:|---:|---:|---|
| Individual | 4 | 442 | 384 | 37 | 1, 4, 2, 3 |
| Individual | 6 | 614 | 550 | 42 | 1, 2, 4, 3 |
| Teams | 4 | 603 | 535 | 38 | 2, 1, 3 |
| Teams | 6 | 716 | 657 | 35 | 3, 1 |

Numbers above are from deterministic seed 2026. In individual play the last remaining player is ranked fourth without needing to finish every piece. In team play the game ends when every member of the winning team has finished; individual finish order does not decide the winning team. Both team UI runs above were won by team 0 (players 1 and 3).

## Defects found and corrected

- A finished player could remain active while unused banked rolls were consumed. Their remaining bank is now cleared immediately and play passes to the next unfinished player.
- Team victory could incorrectly use the first individual finisher when only one unfinished player remained. Team completion is now checked independently of individual rankings.
- Capture snackbars could cover the phone's roll button. Capture/extra-roll feedback now appears in the turn banner.
- Coins were not individually exposed to browser accessibility. Legal coins now have named controls with the same guarded activation for pointer and assistive input.
- Invisible browser accessibility text could overflow compact coin buttons and intercept a neighbouring coin's click. The web shell clips tappable button labels to their own bounds without hiding their accessible names. A saved junction fixture verifies piece 1 moves from 12 to 18 while the gate coin stays at 0.
- Match history used hardcoded roll/capture/duration values. It now records actual game totals and elapsed time. Victory appears before asynchronous history saving finishes.
- Zero-indexed team 0 was rejected by the victory speech service. It now announces Team 1, tested in Tamil and English. Turn announcements use configured player names.
- The dice gleam timer survived screen disposal. It is now cancelled on a new roll and disposal.

## Browser validation

The isolated Chrome run uses `test/support/four_player_browser.dart`, built to a separate `build/four_player_qa` directory and served only on 127.0.0.1:8766. It exposes read-only observations; moves still go through the actual rendered controls. The optional junction fixture is initial test setup only. The long match speeds Flutter animations by 20x while preserving normal game rules and real timers; it is a control-flow check, not a performance benchmark.

The complete Chrome match passed: 863 actions, 442 rolls, 384 moves and 37 automatic bank passes. Final rankings were players 1, 4, 2, 3; winner team ID 0. No browser runtime exceptions occurred. The exact junction pointer-input regression passed before the full match. The final victory screenshot was opened and inspected: it shows the winning red side and the correct first three podium entries, plus Play Again/Menu/Share controls.

Normal-speed sampling ran separately after builds and other tests finished. These are requestAnimationFrame intervals across each roll/automatic-pass window, not GPU-only frame timings or a device guarantee.

| Viewport | Phase | Median interval | 95th percentile | Maximum interval |
|---|---|---:|---:|---:|
| 412 px | Cold first roll | 16.7 ms | 33.6 ms | 649.8 ms |
| 412 px | Warm second roll | 16.7 ms | 17.4 ms | 66.4 ms |
| 1280 px | Cold first roll | 16.7 ms | 18.0 ms | 83.2 ms |
| 1280 px | Warm second roll | 16.7 ms | 17.1 ms | 33.3 ms |

Warm samples are mostly consistent with a 60 Hz browser, with two intervals above 50 ms in the phone-sized warm sample. The cold phone-sized sample has a noticeable approximately 0.65-second hitch. This remains a performance finding, not a claim of lag-free gameplay; its cause has not been established. Headless rendering, first-use initialization and font/shader/audio work need profiling on target hardware before assigning a cause.

Machine-readable results are in `docs/qa/four_player_browser.json`. Retained start, mid-game, final victory, junction fix, and responsive-turn screenshots are in `docs/captures/four_player_*.png`. The rebuilt normal app also passed the real Chrome invitation/remembered-name checks with no runtime errors after the accessibility CSS change.

## Reproduce

```powershell
.\scripts\check_game.ps1
# Build the separate local QA entry point from daayakattai_app:
C:\src\flutter\bin\flutter.bat build web --no-pub --no-wasm-dry-run --no-web-resources-cdn --target test/support/four_player_browser.dart --output build/four_player_qa
# From the workspace root, in another terminal:
.\venv\Scripts\python.exe -m http.server 8766 --bind 127.0.0.1 --directory daayakattai_app/build/four_player_qa
.\venv\Scripts\python.exe scripts/browser_four_player_check.py --only-full
# After builds/tests finish, measure without concurrent heavy work:
.\venv\Scripts\python.exe scripts/browser_four_player_check.py --only-performance
```

## 2026-12-31 Re-Verification & Cold First-Roll Optimization (`ISS-005`, `ISS-006`, `ISS-008`)

After the HUD/board-visibility redesign and Chess/Ludo polish (`PR #1`), live Chrome checks uncovered and resolved a real-browser accessibility regression plus two major cold first-roll bottlenecks:

- **Roll-button `Semantics` fix (`daayakattai_board.dart`):** In the new HUD, the outer `liveRegion` wrapper merged `rollButton`'s `'தாயம் எறி / Roll sticks'` label upward so the button's AX node exposed only `'எறி / Roll'`. Moving the `liveRegion` onto a dedicated `1×1` `Positioned` node and placing `Semantics(label: 'தாயம் எறி / Roll sticks', excludeSemantics: true)` inside `FilledButton.child` restored clean button exposure and allowed unmodified `scripts/browser_four_player_check.py` to complete end-to-end.
- **Silent headless Playwright QA (`scripts/browser_{four_player,identity}_check.py`):** Added `--mute-audio` and a `window.speechSynthesis` no-op init script so automated browser checks no longer send chopped 20× speed TTS to Windows speakers.
- **Live Chrome verification results (2026-12-31):**
  - `.\scripts\check_game.ps1 -BuildWeb`: exit `0`, **104 / 104** tests (`docs/qa/game-check-20261231-141353-597.log`).
  - `.\scripts\check_game.ps1 -Browser`: exit `0`, **104 / 104** tests, all invitation/remembered-identity flows passed, `0` runtime errors (`docs/qa/game-check-20261231-141721-220.log`).
  - Full Chrome 4-player match (`browser_four_player_check.py --only-full`): `JUNCTION INPUT PASS`, `863` actions (`442` rolls, `384` moves, `37` automatic passes), rankings `[0, 3, 1, 2]`, winner team `0`, `0` runtime errors.
  - High-resolution captures inspected: `four_player_{start,midgame,turn_412,turn_1280,result}.png`, `identity_named_invitation.png`, and `redesign_game_412.png`. Active turn highlight (`ISS-007`) matches Player 3 at both `412` and `1280 px`; radial-gradient dice shadows render cleanly. *(Minor non-blocking notes: the transient toast pill at `top: 8` briefly overlaps top safe cell `(0, 7)`, and the AppBar title in `identity_named_invitation.png` truncates to `குடும்ப அழைப்பு / Family inv...`.)*
- **Cold first-roll profiling & fixes (`ISS-008`):** V8 CPU profiling (`Profiler.start`) pinpointed (1) lazy `web.AudioContext()` creation inside `audioplayers_web`'s `recreateNode()` (`358` samples) and (2) deferred Skia WebGL 3D perspective shader compilation at rest (`spin = 6π` reduced to 2D affine; `107` `getProgramParameter`/`getShaderParameter` samples). Fixed via `GameSoundPlayer.warmUp()` calling `setSource()` on `kIsWeb`, `DiceAnimationWidget` using `spin = 0.001` at rest, moving `AnimatedBuilder` inside the dice stage `Container`, replacing per-frame dynamic `BoxShadow` blur with a radial-gradient `_ContactShadow`, and caching Sound/Voice preferences in `DaayakattaiAudioService`.

| Viewport | Phase | Baseline Median / p95 / Max (ms) | After Median / p95 / Max (ms) | Frames > 50 ms | Long tasks (ms) |
|---|---|---:|---:|---:|---|
| 412 px | Cold first roll | 16.7 / 33.4 / **633.1** | 16.7 / 33.5 / **216.6** *(−66%)* | 5 → 5 | `[130, 624, 52, 91, 50, 61]` → `[203, 68, 66, 51, 89, 72]` |
| 412 px | Warm second roll | 16.7 / 16.8 / **49.9** | 16.7 / 16.9 / **66.6** | 0 → 1 | `[54]` → `[63]` |
| 1280 px | Cold first roll | 16.7 / 33.5 / **83.5** | 16.7 / 33.3 / **99.9** | 5 → 2 | `[85, 83, 66, 54]` → `[77, 61]` |
| 1280 px | Warm second roll | 16.7 / 16.8 / **50.0** | 16.7 / 16.9 / **33.4** | 0 → 0 | `[53]` → `[]` |

`412 px` cold first-roll max dropped **416.5 ms (−66%)**. A residual ~`203 ms` first-context spike remains in headless Chrome (measured separately with zero concurrent builds); physical-device profiling is still required (`ISS-010`).

## Limits

Headless Chrome on this computer is not a physical Android performance measurement. A cold first-roll hitch was observed in the final sample despite mostly smooth warm samples; retain that distinction when reporting performance. Real speakers, touch hardware, background/resume and live networking still require device/server testing. Tests improve confidence; they do not prove absence of all logic issues or every possible long-game strategy.
