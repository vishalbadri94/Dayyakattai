import os
import sys
import json
import requests
import re

ROOT_DIR = r"c:\Users\visha\Desktop\Dayyakattai"
KEY_FILE = os.path.join(ROOT_DIR, "deepseek api")
BOARD_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "daayakattai_board.dart")

with open(KEY_FILE, "r") as f:
    api_key = f.read().strip()

def call_deepseek(prompt: str, system: str = "You are an elite Flutter and game design expert.") -> str:
    headers = {
        "Authorization": f"Bearer {api_key}",
        "Content-Type": "application/json"
    }
    data = {
        "model": "deepseek-chat",
        "messages": [
            {"role": "system", "content": system},
            {"role": "user", "content": prompt}
        ],
        "temperature": 0.2
    }
    response = requests.post("https://api.deepseek.com/chat/completions", headers=headers, json=data)
    response.raise_for_status()
    content = response.json()["choices"][0]["message"]["content"]
    code_match = re.search(r"```(?:dart)?\s*([\s\S]*?)```", content)
    if code_match:
        return code_match.group(1).strip()
    return content.strip()

# ==============================================================================
# PROMPT 1: Painter Hopping Motion Math & Piece Drawing
# ==============================================================================
prompt_painter = """
You are the world's master Flutter CustomPainter expert.
We are upgrading `DaayakattaiBoardPainter` in `daayakattai_board.dart`.
Currently, pieces move in a single linear interpolation from start to end (`Offset.lerp(fromCenter, toCenter, moveProgress)`).
We need you to implement physical cell-by-cell parabolic hopping along the actual track waypoints!

Here is the exact specification:
1. `DaayakattaiBoardPainter` fields & constructor:
```dart
class DaayakattaiBoardPainter extends CustomPainter {
  final DaayakattaiGame game;
  final Set<String> validPieceKeys;
  final double pulse;
  final String? movingPieceKey;
  final BoardCoordinate? moveFromCell;
  final List<BoardCoordinate>? moveWaypoints;
  final double moveProgress;

  DaayakattaiBoardPainter({
    required this.game,
    required this.validPieceKeys,
    required this.pulse,
    this.movingPieceKey,
    this.moveFromCell,
    this.moveWaypoints,
    this.moveProgress = 0.0,
  });
```

2. In `_drawPieces(Canvas canvas, Rect boardRect, double cellW, double cellH)`:
   - For all pieces that are NOT moving, group by cell position or draw at home/finished.
   - For the moving piece (`key == movingPieceKey && moveFromCell != null && moveWaypoints != null && moveWaypoints!.isNotEmpty`):
     - Start offset $P_0$:
       `final Offset startOffset = moveFromCell!.x == -1 ? DaayakattaiBoardGeometry.homePieceOffset(boardRect, player.id, piece.id) : DaayakattaiBoardGeometry.cellCenter(boardRect, moveFromCell!.x, moveFromCell!.y);`
     - Trajectory points:
       `final List<Offset> trajectory = [startOffset];`
       For each coordinate $C$ in `moveWaypoints!`:
         `if (C.x == -2) trajectory.add(DaayakattaiBoardGeometry.cellCenter(boardRect, 7, 7));` // Finish in center
         `else trajectory.add(DaayakattaiBoardGeometry.cellCenter(boardRect, C.x, C.y));`
     - If `trajectory.length <= 1`:
       Draw piece at `startOffset`.
     - Else:
       - Total segments: `final int segments = trajectory.length - 1;`
       - Total progress clamped: `final double t = moveProgress.clamp(0.0, 1.0);`
       - Current segment index: `final int segIdx = (t * segments).floor().clamp(0, segments - 1);`
       - Local progress within segment: `final double localProgress = (t * segments) - segIdx;` // in [0.0, 1.0]
       - Ground anchor (2D floor position on wood):
         `final Offset groundPos = Offset.lerp(trajectory[segIdx], trajectory[segIdx + 1], localProgress)!;`
       - Parabolic vertical hop arc:
         `final double hopApex = cellW * 0.70;`
         `final double hopHeight = 4.0 * hopApex * localProgress * (1.0 - localProgress);`
       - Airborne marble center:
         `final Offset marbleCenter = groundPos - Offset(0, hopHeight);`
       - Ground-anchored drop shadow:
         The shadow stays on the wood board at `groundPos + Offset(radius * 0.15, radius * 0.20 + hopHeight * 0.15)`.
         Shadow blur spreads as hopHeight increases: `MaskFilter.blur(BlurStyle.normal, (radius * 0.25) + hopHeight * 0.3)`.
         Shadow opacity softens slightly when higher airborne: `(0.32 - 0.10 * (hopHeight / hopApex)).clamp(0.12, 0.35)`.
       - Airborne scale:
         Marble radius scales slightly during the jump: `final double scaledRadius = (cellW * 0.35) * (1.0 + 0.15 * math.sin(localProgress * math.pi));`
       - Draw the shadow and the marble at `marbleCenter` with `scaledRadius`.

3. In `_drawMarble(Canvas canvas, Offset center, double r, Color marbleColor, bool selected, {Offset? shadowAnchor, double? elevation})`:
   Support drawing the detached drop shadow if `shadowAnchor` is provided, otherwise default to normal contact shadow.

4. `shouldRepaint`:
```dart
  @override
  bool shouldRepaint(covariant DaayakattaiBoardPainter oldDelegate) {
    return pulse != oldDelegate.pulse ||
        moveProgress != oldDelegate.moveProgress ||
        movingPieceKey != oldDelegate.movingPieceKey ||
        moveWaypoints != oldDelegate.moveWaypoints ||
        validPieceKeys.length != oldDelegate.validPieceKeys.length;
  }
```

Please output ONLY the implementation of:
1. `DaayakattaiBoardPainter` class declaration, fields, constructor.
2. `_drawPieces` method.
3. `_drawMarble` method.
4. `shouldRepaint` method.
Do NOT include the rest of the painter (wood background, borders, cells, etc.) to keep the output focused and complete.
"""

print("Requesting Painter Motion from DeepSeek...")
painter_code = call_deepseek(prompt_painter)
with open(os.path.join(ROOT_DIR, "scripts", "deepseek_painter_motion.dart"), "w", encoding="utf-8") as f:
    f.write(painter_code)
print(f"Saved deepseek_painter_motion.dart ({len(painter_code)} bytes).")

# ==============================================================================
# PROMPT 2: State Logic (Turn Chance, Roll Bank Chips, Hopping Execution)
# ==============================================================================
prompt_state = """
You are the world's master Flutter engineer and UI designer.
We are updating `_DaayakattaiBoardState` in `daayakattai_board.dart`.
We need the complete, high-quality implementation of:
1. State variables for hopping motion and turn chance:
   - `List<BoardCoordinate> _activeMoveWaypoints = [];`
   - `BoardCoordinate? _activeFromCell;`
   - `int? _selectedRollValue;`
   - `bool _isDiceRolling = false;`
   - `int _die1 = 0;`
   - `int _die2 = 0;`
   - `String? _turnBannerMessage;`

2. `Widget _buildTurnAndRollBankBar()`:
   - A luxury bar displayed above the board:
     - Avatar circle with current player's marble color (`_teamColor(_game.currentPlayer.teamId)`), glowing gold border, and player icon/text ("P1", "P2", etc.).
     - Player title & status:
       `'Player ${_game.currentPlayer.id + 1} (${_teamDirection(_game.currentPlayer.teamId)})'`
       Subtitle:
       `_game.needsRoll ? '🎲 தாயம் எறி / Roll Dice' : '🎯 காயைத் தேர்வு செய் / Select Pawn'`
     - Capture Bonus Badge:
       If `_game.extraRollGranted` or cut was just made: glowing gold badge `'🎉 வெட்டு! கூடுதல் வாய்ப்பு / Cut Bonus!'`.
     - Interactive Roll Bank Chips:
       If `_game.pendingRolls.isNotEmpty`:
       A horizontal list of selectable roll chips:
       For each roll in `_game.pendingRolls`:
       Chip label: e.g. `1 - தாயம்`, `2 - இரண்டு`, `3 - மூன்று`, `4 - நான்கு`, `5 - வைகல்`, `6 - ஆறு`, `12 - பன்னிரண்டு`.
       Selected chip (`roll.value == _selectedRollValue`): gold background (`Color(0xFFD9A843)`), black text, glowing border.
       Unselected chip: dark wood background (`Color(0xFF3F0E0E)`), gold border, gold text.
       Tapping an unselected chip:
       `setState(() { _selectedRollValue = roll.value; _updateHighlights(); });`

3. `_updateHighlights()`:
   - If `_selectedRollValue == null && _game.hasPendingRolls`:
     `_selectedRollValue = _game.pendingRolls.first.value;`
   - If `_selectedRollValue != null && !_game.pendingRolls.any((r) => r.value == _selectedRollValue)`:
     `_selectedRollValue = _game.hasPendingRolls ? _game.pendingRolls.first.value : null;`
   - Get legal moves for `_selectedRollValue`:
     `final legalMoves = _game.getLegalMoves(specificRollValue: _selectedRollValue);`
   - `_validPieceKeys = legalMoves.map((m) => '${_game.currentPlayerIndex}-${m.pieceId}').toSet();`
   - If `legalMoves.isNotEmpty`, pulse animation runs; else stop.
   - If `_game.hasPendingRolls && !_game.needsRoll && legalMoves.isEmpty`:
     Auto-skip unplayable roll after 1200ms delay:
     `_game.skipCurrentRoll(); _selectedRollValue = _game.hasPendingRolls ? _game.pendingRolls.first.value : null; _updateHighlights();`

4. `_executeMove(Move move, Piece piece)`:
   - Determine roll to use:
     `final rollUsed = move.rollValue > 0 ? move.rollValue : (_selectedRollValue ?? (_game.hasPendingRolls ? _game.pendingRolls.first.value : 1));`
   - Get exact path waypoints:
     `final waypoints = _game.getMovePath(move, piece, rollUsed);`
   - Set:
     `_activeFromCell = piece.state == PieceState.home ? const BoardCoordinate(-1, -1) : piece.coordinate;`
     `_activeMoveWaypoints = waypoints;`
     `_pendingMove = move;`
     `_movingPieceKey = '${_game.currentPlayerIndex}-${piece.id}';`
     `_validPieceKeys.clear();`
     `_pulseController.stop();`
   - Dynamic duration proportional to steps:
     `final hopCount = math.max(1, waypoints.length);`
     `_moveController.duration = Duration(milliseconds: math.max(300, 160 * hopCount));`
     `_moveController.forward(from: 0);`

5. `_handleMoveStatus(AnimationStatus status)`:
   - When completed:
     `final result = _game.applyMove(_pendingMove!, consumedRollValue: _selectedRollValue);`
     `_movingPieceKey = null; _activeMoveWaypoints = []; _activeFromCell = null; _pendingMove = null;`
     - If `result.cutPieces.isNotEmpty`:
       `_audio.speakCut();`
       Show SnackBar: "🎉 வெட்டு! எதிரி காய் வீழ்த்தப்பட்டது! கூடுதல் வாய்ப்பு! / Opponent cut! Extra roll awarded!"
     - If `_game.isGameOver`:
       `_audio.speakVictory(_game.winningTeamId ?? 0);`
       `_handleGameFinished();`
     - Else:
       If `result.turnEnded`:
         `_selectedRollValue = null;`
         `_audio.speakTurn('Player ${_game.currentPlayer.id + 1}');`
       Else:
         If `_game.hasPendingRolls`:
           `_selectedRollValue = _game.pendingRolls.first.value;`
     - `_updateHighlights();`

6. `_rollDice()`:
   - Check `!_moveController.isAnimating && _game.needsRoll && !_isDiceRolling`.
   - Set `_isDiceRolling = true;`
   - Roll from game: `final roll = _game.rollDice();`
   - Store `_die1 = roll.die1; _die2 = roll.die2;`
   - In dice widget's `onAnimationComplete`:
     `setState(() { _isDiceRolling = false; });`
     `_audio.speakRoll(roll.value);`
     If 3-strike forfeit: `_audio.speakForfeit();`
     `_updateHighlights();`

7. Helper: `String _teamDirection(int teamId)`:
   - 0 -> "North / வடக்கு"
   - 1 -> "East / கிழக்கு"
   - 2 -> "South / தெற்கு"
   - 3 -> "West / மேற்கு"

Please output ONLY the Dart code containing these methods and variables.
"""

print("Requesting State Motion & Turn Management from DeepSeek...")
state_code = call_deepseek(prompt_state)
with open(os.path.join(ROOT_DIR, "scripts", "deepseek_state_motion.dart"), "w", encoding="utf-8") as f:
    f.write(state_code)
print(f"Saved deepseek_state_motion.dart ({len(state_code)} bytes).")

print("Both components successfully generated by DeepSeek!")
