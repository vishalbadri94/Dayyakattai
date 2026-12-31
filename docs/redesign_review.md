# Daayakattai redesign — review notes

## Product intent
Keep the complete game menus for regular players. Add an invitation shortcut in which a family organiser prepares the table and shares a link; recipients bypass onboarding, room-code entry, mode configuration, and seat selection. The game should help generations spend time together, with readable Tamil/English controls and spoken guidance.

## Implemented visual and local-play changes
- Forest-green, ivory, and brass surfaces across launch, onboarding, menus, and gameplay.
- Welcome menu with pass-and-play, computer practice, and online shortcuts.
- Separate local, computer, online, and custom match options.
- Navigation rail on desktop and compact navigation bar on phones.
- Shared responsive gameplay layout with a prominent next action, square board, large roll and roll-selection controls, and readable player progress.
- Simplified board artwork, preserved safe cells, player colours, coordinates, and movement paths.
- Secondary actions moved into a menu. Restart requires confirmation.
- Local games omit the video header.
- Piece taps and highlights are blocked during dice animation and the rolling phase.
- The latest roll is displayed and announced, rather than the first banked roll.

## Validation
The targeted UI/rules/storage/dice/movement/simulation suite passed 36 tests during the initial pass. The final suite adds enlarged-text gameplay and both dashboard navigation layouts (39 checks). Gameplay rendering was checked at 320×568, 412×915, 768×1024, 1024×768, and 1440×900, plus 150% text at 413×915. Every dashboard section is checked on phone and desktop. Preview images are in docs/captures/redesign_*.png. A JavaScript web release build also completed successfully. The existing storage/TTS plugins are not WebAssembly-compatible. These are widget-rendered previews; physical-device, voice, camera, and remote-network validation is still required.

## Existing multiplayer gap
The current room lobby simulates joining, RTM echoes messages locally, and the video App ID defaults to empty. Invitation services use different URL formats and are not wired into application navigation. These are not production-ready remote sessions. A real session service, authoritative state synchronisation, seat reservation, reconnect support, hosted link routing, and configured video credentials remain necessary before invitation-first family play can be shipped.

## Confirmed rules and brass dice follow-up
The user confirmed: only 1 deploys a piece; 1, 5, 6, and 12 grant unlimited repeat rolls; all players traverse the outer path in one fixed direction. Regression tests cover 40 consecutive bonuses, deployment values for both piece counts, and every arm's full outer loop.

Setup now exposes 4 or 6 pieces before selecting local, computer, online, or custom play. Both local and computer launches are checked to receive six pieces. The existing engine allocates pieces per player; the requested per-team total versus per-player allocation in multi-person teams is awaiting clarification.

The dice now have brass facets and recessed pips. Their 1.3-second animation gathers, shakes, releases, tumbles, rebounds, and settles two sticks with slightly varied resting angles. Tap and flick are supported. Final faces are not revealed during the initial hand-gather phase. Original generated brass-contact audio follows the contact timeline, with a separate quieter piece tap. Both are bundled for offline playback through audioplayers; sound and voice preferences are respected. Physical speaker/headphone and hand-feel review remains necessary.

The sound generator is scripts/generate_brass_audio.py. Playback uses the package's documented AssetSource API: https://pub.dev/packages/audioplayers

## Startup repair
The application now opens directly to the game menu, without a forced splash delay or first-run introduction. The optional onboarding-complete write has a timeout. Unused external font stylesheets and the obsolete JavaScript sound synthesiser were removed. The HTML boot screen displays loading status and a retry control instead of an unexplained small illustration.

The release was built using --no-web-resources-cdn, so its renderer is served locally. A fresh Chrome profile reached the menu in 2.212 seconds with no startup external requests, opened Play → Play Now, and rolled the dice without runtime exceptions. This is a local machine measurement, not a guarantee for other devices. Screenshot: docs/captures/browser_gameplay.png. Two startup/navigation regressions and the 13 existing redesigned-screen checks passed.

For a local release preview, run scripts/serve_game.ps1. Use -Rebuild after source changes. The server binds only to 127.0.0.1:8765. Browser automation: scripts/browser_startup_check.cjs (requires an isolated Chrome debug instance on port 9223).

## Integrated player homes and automatic passing
Player names are now placed inside their colour/arm home areas, with the current player's name outlined. The separate player progress list and portrait Players accordion are removed. Wider controls use a narrower companion column; portrait controls use a compact dice/result row. The next action is shown without duplicating the player list.

Manual Skip is removed. Once rolling is complete, if the entire bank has no legal moves, an explanation appears briefly and unusable values are consumed automatically before the next player. Pending legal moves and required bonus rolls prevent that automatic transition. The advancement timer is cancelled on reset, disposal, and highlight changes.

The dice stage no longer contains result text. Standalone dice show feedback beneath the stage; gameplay uses a separate number panel beside/below the stage. Tests cover automatic progression, preservation of legal banked moves, geometric separation of result/artwork, and names avoiding six home pieces.

Reference requested by the user: Ludo King, especially player identity located at colour positions rather than a separate list. Official reference: https://ludoking.com/ and the publisher screenshots at https://play.google.com/store/apps/details?id=com.ludo.king . This does not change Daayakattai rules into Ludo rules.

Validation for the integrated-home/automatic-turn update: 52 targeted tests passed, release build succeeded, and real Chrome checks passed at 1280px and 412px widths. Both opened the game and rolled without runtime exceptions. The phone check also observed automatic progression after an unusable roll. Captures: docs/captures/browser_gameplay_1280.png and browser_gameplay_412.png. The local preview remains on http://localhost:8765/.

## Stronger turn visibility
The current player's whole home quadrant now has a coloured tint and thick gold outline. Their nameplate is solid gold with dark bold text and a soft glow. A bordered banner explicitly names the player and says YOUR TURN / உங்கள் முறை above the next action. These are steady highlights rather than flashing effects. The 17 relevant automatic-turn and responsive-screen checks passed.

## Player identity and shareable invitations
Implemented persistent internal player IDs, automatic first-time adoption of a supplied name/ID, one-time name entry when no name is provided, returning-player protection, and generic Copy/Share personal URLs. The host invitation UI replaces the simulated online-host path in normal game setup. Saved identity appears in Profiles and local/computer setup. Names edited in Profiles keep the same ID.

73 targeted tests passed and the web release built successfully. Real Chrome checks verified copied personal links, cold/warm entry, first-time naming, reload persistence, and no runtime exceptions. See docs/player_identity_and_invitations.md for the distinction between completed identity handling and remaining hosted/native-link/multiplayer infrastructure. The entry screen explicitly does not claim a live game connection.

## Four-player start-to-finish validation

102 regression checks passed, including 20 natural seeded engine matches and four complete UI games across individual/team modes and both piece counts. A complete isolated Chrome game finished with 442 rolls, 384 moves, correct final rankings and no runtime exceptions. Fixed finished-player turn retention, incorrect team victory selection, capture notifications covering controls, missing/overlapping browser coin accessibility hit regions, hardcoded match statistics, first-team victory speech and dice timer cleanup. Normal preview rebuilt; invitation browser checks passed again.

Warm real-time browser samples were mostly near 60 Hz. A cold phone-sized first-roll sample still showed a 649.8 ms frame interval; do not describe performance as lag-free or verified on physical phones. Full methods, evidence and remaining limits: docs/four_player_validation.md and docs/qa/four_player_browser.json. Nothing was published and live multiplayer latency remains untested.
