import os
import sys
import json
import requests
import re

ROOT_DIR = r"c:\Users\visha\Desktop\Dayyakattai"
KEY_FILE = os.path.join(ROOT_DIR, "deepseek api")
TEST_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "test", "daayakattai_motion_rules_test.dart")

with open(KEY_FILE, "r") as f:
    api_key = f.read().strip()

def call_deepseek(prompt: str, system: str = "You are a master Flutter/Dart test architect.") -> str:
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

prompt = """
Write a comprehensive, 100% green Flutter test file `test/daayakattai_motion_rules_test.dart` for the Dayyakattai project.
Imports needed:
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:daayakattai_app/daayakattai_engine.dart';
```

Test cases to implement in `group('Daayakattai Motion & Rules Tests', () { ... })`:
1. 'Deploy generates single waypoint at startOuterIndex':
   - Create `DaayakattaiGame(mode: GameMode.fourPlayer)`.
   - Setup debug roll 1 via `game.debugAddPendingRoll(1)`.
   - Get legal moves. Find deploy move.
   - Call `game.getMovePath(deployMove, game.currentPlayer.pieces[deployMove.pieceId], 1)`.
   - Verify `path.length == 1` and `path[0] == Board.coordinateAt(game.currentPlayer.startOuterIndex)`.

2. 'Outer track move generates N consecutive waypoints':
   - Setup a piece on outer track at step 5.
   - Setup debug roll 5 via `game.debugAddPendingRoll(5)`.
   - Get outer move. Call `game.getMovePath(move, piece, 5)`.
   - Verify `path.length == 5`.
   - Verify each step `path[s]` matches `Board.coordinateAt((piece.outerIndex + s + 1) % Board.outerLength)`.

3. 'Finish move steps into center (7, 7)':
   - Setup a piece on innerPath near finish (e.g. last inner step).
   - Get finish move.
   - Verify last coordinate of `getMovePath` is `const BoardCoordinate(7, 7)`.

4. 'Roll Bank consumption in arbitrary order':
   - Add rolls `[1, 5]` using `game.debugAddPendingRoll(1); game.debugAddPendingRoll(5);`.
   - Deploy piece with roll 1 using `consumedRollValue: 1`.
   - Verify remaining pending roll is `5`.
   - Advance piece with roll 5 using `consumedRollValue: 5`.
   - Verify `game.pendingRolls.isEmpty`.

5. 'Capture (Vettu) grants extra roll and unlocks inner track':
   - Setup opponent piece on an outer non-malai cell.
   - Move current player's piece to that cell.
   - Verify opponent piece is sent home.
   - Verify `game.currentPlayer.hasVettu == true`.
   - Verify `result.cutPieces.isNotEmpty`.
   - Verify `game.extraRollGranted == true` and `game.needsRoll == true`.

Output ONLY the complete, compilable Dart test code enclosed in ```dart ... ```.
"""

print("Requesting test suite from DeepSeek...")
test_code = call_deepseek(prompt)
with open(TEST_FILE, "w", encoding="utf-8") as f:
    f.write(test_code)

print(f"Successfully generated {TEST_FILE} ({len(test_code)} bytes) via DeepSeek!")
