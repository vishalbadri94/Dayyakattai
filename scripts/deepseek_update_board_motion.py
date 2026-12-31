import os
import sys
import re
from openai import OpenAI

ROOT_DIR = r"c:\Users\visha\Desktop\Dayyakattai"
KEY_FILE = os.path.join(ROOT_DIR, "deepseek api")
TARGET_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "daayakattai_board.dart")

with open(KEY_FILE, "r") as f:
    api_key = f.read().strip()

with open(TARGET_FILE, "r", encoding="utf-8") as f:
    board_content = f.read()

prompt = f"""
You are the world's master Flutter engineer and game animation designer.
We need to update `daayakattai_board.dart` to implement:
1. Cell-by-cell physical hopping motion for pieces along the cruciform track (instead of a single diagonal shortcut line across the wood).
2. Parabolic hopping arcs ($z = 4 \\cdot h \\cdot p \\cdot (1 - p)$) with dynamic detached drop shadows that expand when airborne and snap tight on cell landings.
3. Interactive Roll Bank chips: when player rolls multiple bonus numbers (e.g. [1, 5]), display golden selectable roll chips so the player can see all rolled numbers, tap to choose which roll to use, and see valid moves update.
4. Player Chance Banner: high-end banner showing whose turn it is, their team marble icon, current turn status ("🎲 தாயம் எறி / Roll Dice" or "🎯 காயைத் தேர்வு செய் / Select Pawn"), and celebration badges on capture bonus ("🎉 வெட்டு! கூடுதல் வாய்ப்பு! / Cut Bonus!").
5. Turn transitions: when all rolls are spent, announce next player's turn ("Player X, உங்கள் முறை / Your Turn"). If a piece captures an opponent (Vettu), award an extra roll and announce it.

Here is the current content of `daayakattai_board.dart`:
```dart
{board_content}
```

REQUIREMENTS:
1. In `DaayakattaiBoardPainter`:
   - Replace `final BoardCoordinate? moveToCell;` with `final List<BoardCoordinate>? moveWaypoints;`
   - In constructor:
     ```dart
     DaayakattaiBoardPainter({{
       required this.game,
       required this.validPieceKeys,
       required this.pulse,
       this.movingPieceKey,
       this.moveFromCell,
       this.moveWaypoints,
       this.moveProgress = 0.0,
     }});
     ```
   - In `_drawPieces`:
     When `key == movingPieceKey && moveFromCell != null && moveWaypoints != null && moveWaypoints!.isNotEmpty`:
     - Start offset $P_0$:
       `moveFromCell!.x == -1 ? DaayakattaiBoardGeometry.homePieceOffset(boardRect, player.id, piece.id) : DaayakattaiBoardGeometry.cellCenter(boardRect, moveFromCell!.x, moveFromCell!.y)`
     - Build trajectory points $T = [P_0]$:
       For each coordinate $C$ in `moveWaypoints!`:
         If $C.x == -2$ (finish): add `DaayakattaiBoardGeometry.cellCenter(boardRect, 7, 7)`
         Else: add `DaayakattaiBoardGeometry.cellCenter(boardRect, C.x, C.y)`
     - Total segments $S = T.length - 1$:
       Progress $t = moveProgress.clamp(0.0, 1.0)$.
       Segment index $k = (t * S).floor().clamp(0, S - 1)$.
       Local progress $p = (t * S) - k$.
       Ground center $G = Offset.lerp(T[k], T[k + 1], p)!$.
       Vertical hop elevation:
       $hopHeight = cellW * 0.75 * 4 * p * (1 - p)$.
       Marble center: $center = G - Offset(0, hopHeight)$.
       Airborne scale: $hopScale = 1.0 + 0.18 * math.sin(p * math.pi)$.
       Shadow stays on the board at $G + Offset(radius * 0.18, radius * 0.22)$ with blur scaling with $hopHeight$.
     - When piece is not moving, render it as before with `_drawGlassMarble` and stacking offsets.

2. In `_DaayakattaiBoardState`:
   - State variables:
     `List<BoardCoordinate> _activeMoveWaypoints = [];`
     `BoardCoordinate? _activeFromCell;`
     `int? _selectedRollValue;`
   - In `_updateHighlights()`:
     If `_selectedRollValue == null && _game.hasPendingRolls`:
       `_selectedRollValue = _game.pendingRolls.first.value;`
     Get legal moves for `_selectedRollValue`:
     `final legalMoves = _game.getLegalMoves(specificRollValue: _selectedRollValue);`
     `_validPieceKeys = legalMoves.map((m) => '${{_game.currentPlayerIndex}}-${{m.pieceId}}').toSet();`
     `if (legalMoves.isNotEmpty) _pulseController.repeat(reverse: true); else _pulseController.stop();`
   - In `_executeMove(Move move, Piece piece)`:
     `final waypoints = _game.getMovePath(move, piece, move.rollValue > 0 ? move.rollValue : (_selectedRollValue ?? 1));`
     `_activeFromCell = piece.state == PieceState.home ? const BoardCoordinate(-1, -1) : piece.coordinate;`
     `_activeMoveWaypoints = waypoints;`
     Scale duration based on hop count:
     `_moveController.duration = Duration(milliseconds: math.max(280, 160 * waypoints.length));`
     `_moveController.forward(from: 0);`
   - In `_handleMoveStatus(AnimationStatus status)`:
     When completed:
     `final result = _game.applyMove(_pendingMove!, consumedRollValue: _selectedRollValue);`
     Clear move state: `_movingPieceKey = null; _activeMoveWaypoints = []; _activeFromCell = null; _pendingMove = null;`
     Check captures:
     `if (result.cutPieces.isNotEmpty) _audio.speakCut();`
     If game over:
     `_handleGameFinished();`
     Else:
       If `result.turnEnded`:
         `_selectedRollValue = null;`
         `_audio.speakTurn('Player ${{_game.currentPlayer.id + 1}}');`
       Else:
         If `_game.hasPendingRolls`:
           `_selectedRollValue = _game.pendingRolls.first.value;`
     `_updateHighlights();`

3. UI & Player Chance Header:
   - Replace the simple text on lines 926-936 with a rich Player Turn & Roll Bank bar:
     - Avatar circle with current player's marble color (`_teamColor(_game.currentPlayer.teamId)`) and glowing ring.
     - Text: `'Player ${{_game.currentPlayer.id + 1}} • ${{_game.needsRoll ? "தாயம் எறி / Roll Dice" : "காயைத் தேர்வு செய் / Select Move"}}'`
     - Roll Bank Chips:
       If `_game.pendingRolls.isNotEmpty`:
       Row of selectable chips for each pending roll:
       e.g. `[ 1 - தாயம் ]`, `[ 5 - வைகல் ]`, etc.
       Selected chip is highlighted in gold (`Color(0xFFD9A843)`).
       Tapping an unselected chip sets `_selectedRollValue = roll.value` and updates highlights!
   - In `CustomPaint(painter: DaayakattaiBoardPainter(...))`:
     Pass `moveWaypoints: _activeMoveWaypoints`, `moveFromCell: _activeFromCell`, `movingPieceKey: _movingPieceKey`, `moveProgress: _moveAnimation.value`.

4. Integrity & Compilation:
   - Keep all existing features: Scenario tester dialog, share button, audio toggle, reset button, glass marble photorealism, wood slab, gold inlays, safe cells, and dice widget.
   - Compiles with ZERO errors.

Output the COMPLETE, production-ready, fully compilable file `daayakattai_board.dart`.
Output ONLY the Dart code enclosed in ```dart ... ```.
"""

print("Calling DeepSeek (deepseek-chat) to update daayakattai_board.dart with hopping motion & player chance UI...")
client = OpenAI(api_key=api_key, base_url="https://api.deepseek.com")

response = client.chat.completions.create(
    model="deepseek-chat",
    messages=[
        {"role": "system", "content": "You are a master Flutter custom painter and animation engineer. Output complete, compilable, flawless Dart code."},
        {"role": "user", "content": prompt}
    ],
    temperature=0.1,
    max_tokens=8192
)

content = response.choices[0].message.content
match = re.search(r"```dart\s*(.*?)\s*```", content, re.DOTALL)
dart_code = match.group(1) if match else content

with open(TARGET_FILE, "w", encoding="utf-8") as f:
    f.write(dart_code)

print(f"Successfully updated {TARGET_FILE} ({len(dart_code)} bytes).")
