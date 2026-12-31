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

## Limits

Headless Chrome on this computer is not a physical Android performance measurement. A cold first-roll hitch was observed in the final sample despite mostly smooth warm samples; retain that distinction when reporting performance. Real speakers, touch hardware, background/resume and live networking still require device/server testing. Tests improve confidence; they do not prove absence of all logic issues or every possible long-game strategy.
