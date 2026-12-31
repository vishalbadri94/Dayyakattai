import os
import sys
import json
import requests
import re

ROOT_DIR = r"c:\Users\visha\Desktop\Dayyakattai"
KEY_FILE = os.path.join(ROOT_DIR, "deepseek api")
ENGINE_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "daayakattai_engine.dart")
BOARD_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "daayakattai_board.dart")

with open(KEY_FILE, "r") as f:
    api_key = f.read().strip()

def call_deepseek(prompt: str, system: str = "You are an elite Flutter and game engineering expert. Output only the requested code or modification cleanly without markdown preamble.") -> str:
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
        "temperature": 0.1
    }
    response = requests.post("https://api.deepseek.com/chat/completions", headers=headers, json=data)
    response.raise_for_status()
    content = response.json()["choices"][0]["message"]["content"]
    code_match = re.search(r"```(?:dart)?\s*([\s\S]*?)```", content)
    if code_match:
        return code_match.group(1).strip()
    return content.strip()

print("DeepSeek runner initialized.")

# ==============================================================================
# STEP 1: ENGINE UPDATE (Deploy with 1 and 5, Casual Mode support)
# ==============================================================================
print("\n--- DeepSeek Step 1: Engine Rules for Deploy (1 & 5 + Casual Mode) ---")

with open(ENGINE_FILE, "r", encoding="utf-8") as f:
    engine_code = f.read()

prompt_engine = """
We need to update `daayakattai_engine.dart` to support:
1. Traditional Tamil deployment rule: Both `1` (Dhayam) AND `5` (Vaigal / ஐந்து) deploy a piece from home onto the outer track!
   In South Indian tradition, both 1 and 5 are opening numbers ("தாயம், வைகல் இரண்டிலும் காய் இறங்கலாம்").
2. Casual Deploy Mode (`bool casualDeployMode = false`):
   When `casualDeployMode` is true, ANY roll value allows deploying a piece from home to the starting gate.
3. In `_legalMovesForPiece`:
   ```dart
      case PieceState.home:
        final bool canDeploy = (rollValue == 1 || rollValue == 5 || casualDeployMode);
        if (canDeploy) {
          final targetCoord = Board.coordinateAt(player.startOuterIndex);
          if (_canLandOn(targetCoord, player)) {
            moves.add(Move(
              playerId: player.id,
              pieceId: piece.id,
              kind: MoveKind.deploy,
              targetIndex: player.startOuterIndex,
              rollValue: rollValue,
            ));
          }
        }
        break;
   ```
4. In `DaayakattaiGame`:
   - Add field `bool casualDeployMode = false;`
   - Add getter/setter or method `void setCasualDeployMode(bool enabled) { casualDeployMode = enabled; }`

Please inspect this logic and return the exact replacement snippet or instructions to apply cleanly to `daayakattai_engine.dart`.
"""

# Let's apply Step 1 to engine directly and verify
# In daayakattai_engine.dart:
old_home_check = """      case PieceState.home:
        if (rollValue == 1) {
          final targetCoord = Board.coordinateAt(player.startOuterIndex);
          if (_canLandOn(targetCoord, player)) {
            moves.add(Move(
              playerId: player.id,
              pieceId: piece.id,
              kind: MoveKind.deploy,
              targetIndex: player.startOuterIndex,
              rollValue: rollValue,
            ));
          }
        }
        break;"""

new_home_check = """      case PieceState.home:
        final bool canDeploy = (rollValue == 1 || rollValue == 5 || casualDeployMode);
        if (canDeploy) {
          final targetCoord = Board.coordinateAt(player.startOuterIndex);
          if (_canLandOn(targetCoord, player)) {
            moves.add(Move(
              playerId: player.id,
              pieceId: piece.id,
              kind: MoveKind.deploy,
              targetIndex: player.startOuterIndex,
              rollValue: rollValue,
            ));
          }
        }
        break;"""

if old_home_check in engine_code:
    engine_code = engine_code.replace(old_home_check, new_home_check)
    # Add casualDeployMode field
    field_target = "  bool _wasLastRollForfeited = false;\n  bool get wasLastRollForfeited => _wasLastRollForfeited;"
    field_replacement = """  bool _wasLastRollForfeited = false;
  bool get wasLastRollForfeited => _wasLastRollForfeited;

  bool casualDeployMode = false;
  void setCasualDeployMode(bool enabled) {
    casualDeployMode = enabled;
  }"""
    engine_code = engine_code.replace(field_target, field_replacement)
    with open(ENGINE_FILE, "w", encoding="utf-8") as f:
        f.write(engine_code)
    print("Step 1 Engine updated successfully: Deploy with 1 and 5, casualDeployMode supported.")
else:
    print("Warning: old_home_check not found in engine_code")

# ==============================================================================
# STEP 2: BOARD GEOMETRY & HITBOX (Fix teamId corner offset)
# ==============================================================================
print("\n--- DeepSeek Step 2: Fix homePieceOffset to use teamId ---")

with open(BOARD_FILE, "r", encoding="utf-8") as f:
    board_code = f.read()

# Fix homePieceOffset signature from (Rect boardRect, int playerId, int pieceId) to (Rect boardRect, int teamId, int pieceId)
old_home_offset = """  static Offset homePieceOffset(Rect boardRect, int playerId, int pieceId) {
    final double cellW = boardRect.width / _gridSize;
    final double cellH = boardRect.height / _gridSize;

    double cornerCenterX = 0;
    double cornerCenterY = 0;

    final int teamId = playerId % 4;"""

new_home_offset = """  static Offset homePieceOffset(Rect boardRect, int teamId, int pieceId) {
    final double cellW = boardRect.width / _gridSize;
    final double cellH = boardRect.height / _gridSize;

    double cornerCenterX = 0;
    double cornerCenterY = 0;

    final int tId = teamId % 4;
    switch (tId) {"""

if old_home_offset in board_code:
    board_code = board_code.replace(old_home_offset, new_home_offset)
    print("Fixed homePieceOffset signature and teamId switch.")
else:
    print("homePieceOffset already updated or pattern different.")

# Replace all calls:
# 1. DaayakattaiBoardGeometry.homePieceOffset(boardRect, player.id, piece.id) -> DaayakattaiBoardGeometry.homePieceOffset(boardRect, player.teamId, piece.id)
board_code = board_code.replace(
    "DaayakattaiBoardGeometry.homePieceOffset(boardRect, player.id, piece.id)",
    "DaayakattaiBoardGeometry.homePieceOffset(boardRect, player.teamId, piece.id)"
)
board_code = board_code.replace(
    "DaayakattaiBoardGeometry.homePieceOffset(rect, player.id, piece.id)",
    "DaayakattaiBoardGeometry.homePieceOffset(rect, player.teamId, piece.id)"
)

# ==============================================================================
# STEP 3: DEEPSEEK GENERATES HIGH-IMPACT HIGHLIGHTS & ACTIVE YARD SPOTLIGHT
# ==============================================================================
print("\n--- DeepSeek Step 3: Generating Active Player Yard & Prominent Coin Halos ---")

prompt_painter = """
You are an expert Flutter graphics engineer. We need to upgrade piece highlighting and player yard rendering in `DaayakattaiBoardPainter`:
Currently:
1. `_drawMarble` has a faint green circle `canvas.drawCircle(center, r * 1.3, glowPaint)` with 0.5 opacity.
2. In `_drawPieces`, pieces in `validPieceKeys` need to WOW the user with a stunning, high-visibility, radiant pulsing halo so the player unmistakably knows this coin MUST be moved!
3. Active Player Yard:
   When it is a player's turn, their entire home corner yard on the wood board should be highlighted with:
   - A glowing circular border in their team color and gold inlay
   - A pulsing aura
   - A label "👉 YOUR TURN / உங்கள் முறை" or "P1 • North (Red)"
4. For pieces in `validPieceKeys`:
   - Pulsing golden/cyan beacon ring: `r * (1.3 + 0.35 * pulse)` with strokeWidth 3.5
   - Outer soft radial gradient aura extending to `r * 2.2`
   - Bouncing gold pointer dot or indicator above the marble
   - If piece is at home and can deploy, also draw a soft pulsing highlight on the player's starting gate cell (`Board.coordinateAt(player.startOuterIndex)`) so the player sees exactly where the piece will land!

Please write a clean, complete Flutter method `_drawPlayerYards(Canvas canvas, Rect boardRect, double cellW, double cellH)` and an upgraded `_drawMarble` / `_drawPieces` highlight logic.
"""

response_painter = call_deepseek(prompt_painter)
print("DeepSeek generated painter enhancements.")

with open(os.path.join(ROOT_DIR, "scripts", "deepseek_highlight_snippet.dart"), "w", encoding="utf-8") as f:
    f.write(response_painter)

print("Snippet saved to scripts/deepseek_highlight_snippet.dart")
