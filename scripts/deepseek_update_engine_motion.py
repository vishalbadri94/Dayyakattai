import os
import sys
import re
from openai import OpenAI

ROOT_DIR = r"c:\Users\visha\Desktop\Dayyakattai"
KEY_FILE = os.path.join(ROOT_DIR, "deepseek api")
TARGET_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "daayakattai_engine.dart")

with open(KEY_FILE, "r") as f:
    api_key = f.read().strip()

with open(TARGET_FILE, "r", encoding="utf-8") as f:
    engine_content = f.read()

prompt = f"""
You are the world's master Dart and game engine architect.
We need to update `daayakattai_engine.dart` for the traditional South Indian Daayakattai game to support:
1. Accurate cell-by-cell path waypoint generation (`getMovePath`) for animated hopping motion along the cruciform track.
2. Flexible Roll Bank move selection: allow players who rolled multiple dice (e.g., [1, 5]) to choose which roll to apply to which piece in any order.
3. Traditional Vettu (Capture) bonus turn: when an opponent's piece is cut, grant an extra roll/chance (`extraRollGranted = true`, player gets an extra roll).
4. `Move` class enhancement: add `final int rollValue` (defaulted or optional with backwards-compatible constructor) so a Move explicitly knows which roll it was generated from.

Here is the current content of `daayakattai_engine.dart`:
```dart
{engine_content}
```

REQUIREMENTS:
1. In `class Move`:
   Add `final int rollValue;`
   Update constructor:
   ```dart
   const Move({{
     required this.playerId,
     required this.pieceId,
     required this.kind,
     required this.targetIndex,
     this.rollValue = 0,
   }});
   ```
   Update `operator ==`, `hashCode`, and `toString()`.

2. In `DaayakattaiGame`:
   - `List<Move> getLegalMoves({{int? specificRollValue}})`:
     If `specificRollValue != null`, calculate legal moves for that roll value.
     Otherwise, if `_pendingRolls.isNotEmpty`, calculate legal moves for all distinct values in `_pendingRolls` (or for `_pendingRolls.first` if preferred, but ideally union of all legal moves tagged with their `rollValue`).
     Every Move created in `_legalMovesForPiece` must set `rollValue: rollValue`.

   - `List<BoardCoordinate> getMovePath(Move move, Piece piece, int rollValue)`:
     Returns the sequential ordered list of `BoardCoordinate`s that the piece traverses during this move:
     - `MoveKind.deploy`:
       Start: player home (e.g. `BoardCoordinate(-1, -1)` or home quadrant offset).
       End: `Board.coordinateAt(player.startOuterIndex)`.
       Returns `[Board.coordinateAt(player.startOuterIndex)]` (or with from cell).
     - `MoveKind.outerMove`:
       Traverses `rollValue` steps forward along `Board.outerTrack`:
       For step `s = 1` to `rollValue`:
         Index is `(piece.outerIndex + s) % Board.outerLength`.
         Add `Board.outerTrack[index]` to waypoints.
     - `MoveKind.enterInner`:
       Starting from the gate, steps into `player.innerPath` from index 0 up to `move.targetIndex`.
       Waypoints: `[for (int i = 0; i <= move.targetIndex; i++) player.innerPath[i]]`.
     - `MoveKind.innerMove`:
       Steps from `piece.innerIndex + 1` up to `move.targetIndex` in `player.innerPath`.
       Waypoints: `[for (int i = piece.innerIndex + 1; i <= move.targetIndex; i++) player.innerPath[i]]`.
     - `MoveKind.finish`:
       Steps from current inner position to the end of inner path, and finally into center HOME `BoardCoordinate(7, 7)`.
       End waypoint is `BoardCoordinate(7, 7)`.

   - In `TurnResult applyMove(Move move, {{int? consumedRollValue}})`:
     - Determine the roll to consume:
       If `consumedRollValue != null`, find the first roll in `_pendingRolls` where `roll.value == consumedRollValue`.
       Else if `move.rollValue > 0`, find the first roll in `_pendingRolls` where `roll.value == move.rollValue`.
       Else remove `_pendingRolls.removeAt(0)`.
     - Execute the move on the piece as before.
     - Check captures (`_captureAtOuterIndex`).
     - If `cutPieces.isNotEmpty`:
       `player.hasVettu = true;`
       In traditional rules, capturing an opponent awards an extra chance!
       So `extraRollGranted = true;`
       If `_pendingRolls.isEmpty`, `_rollingPhase = true;` (player rolls again)!
     - If `_pendingRolls.isEmpty` and no extra roll granted:
       `_advanceToNextPlayer();`
     - Return `TurnResult(...)` with `extraRollGranted` reflecting if a cut occurred.

3. Compatibility & Quality:
   - Ensure ALL existing 19 tests continue to pass!
   - Ensure `isLegal(move)` works cleanly with the enhanced `Move`.
   - Preserve all existing public methods (`debugSetupPiece`, `debugSetupGameState`, `debugAddPendingRoll`, `canLandOn`, `skipCurrentRoll`, etc.).
   - Zero compilation errors.

Generate the COMPLETE, production-ready, fully compilable `daayakattai_engine.dart`.
Output ONLY the Dart code enclosed in ```dart ... ```.
"""

print("Calling DeepSeek (deepseek-chat) to update daayakattai_engine.dart...")
client = OpenAI(api_key=api_key, base_url="https://api.deepseek.com")

response = client.chat.completions.create(
    model="deepseek-chat",
    messages=[
        {"role": "system", "content": "You are a master Dart software engineer. Output complete, compilable, elegant code with zero errors."},
        {"role": "user", "content": prompt}
    ],
    temperature=0.1,
    max_tokens=8100
)

content = response.choices[0].message.content
match = re.search(r"```dart\s*(.*?)\s*```", content, re.DOTALL)
dart_code = match.group(1) if match else content

with open(TARGET_FILE, "w", encoding="utf-8") as f:
    f.write(dart_code)

print(f"Successfully updated {TARGET_FILE} ({len(dart_code)} bytes).")
