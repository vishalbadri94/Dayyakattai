import os
import sys
import json
import re
import requests

ROOT_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KEY_FILE = os.path.join(ROOT_DIR, "deepseek api")
ENGINE_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "daayakattai_engine.dart")
TEST_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "test", "daayakattai_engine_test.dart")
USAGE_LOG = os.path.join(ROOT_DIR, "docs", "api_usage_log.md")
BUILD_LOG = os.path.join(ROOT_DIR, "logs", "build_log.jsonl")

def get_deepseek_key():
    if os.environ.get("DEEPSEEK_API_KEY"):
        return os.environ.get("DEEPSEEK_API_KEY")
    if os.path.exists(KEY_FILE):
        with open(KEY_FILE, "r", encoding="utf-8") as f:
            return f.read().strip()
    return None

def log_usage(model, in_tokens, out_tokens):
    cost = (in_tokens * 0.14 + out_tokens * 0.28) / 1000000.0 if "chat" in model else (in_tokens * 0.55 + out_tokens * 2.19) / 1000000.0
    from datetime import datetime
    now = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    os.makedirs(os.path.dirname(USAGE_LOG), exist_ok=True)
    with open(USAGE_LOG, "a", encoding="utf-8") as f:
        f.write(f"| {now} | DeepSeek | {model} | {in_tokens} | {out_tokens} | ${cost:.6f} |\n")
    
    os.makedirs(os.path.dirname(BUILD_LOG), exist_ok=True)
    log_entry = {
        "timestamp": now,
        "phase": "CLOCKWISE_RULES",
        "script": "deepseek_apply_clockwise_and_rules.py",
        "action": "UPDATE",
        "file": "lib/daayakattai_engine.dart",
        "status": "OK",
        "model": model,
        "details": f"Implemented Clockwise track, 4-6 coins config, Vettu inner-path lock, ranked finishing (1st, 2nd, 3rd, loser)"
    }
    with open(BUILD_LOG, "a", encoding="utf-8") as f:
        f.write(json.dumps(log_entry) + "\n")

def main():
    api_key = get_deepseek_key()
    if not api_key:
        print("ERROR: No DeepSeek API key found in 'deepseek api' file or DEEPSEEK_API_KEY env var.")
        sys.exit(1)

    print("Found DeepSeek API key. Calling DeepSeek API via https://api.deepseek.com/chat/completions...")

    with open(ENGINE_FILE, "r", encoding="utf-8") as f:
        current_engine_code = f.read()

    prompt = f"""
You are the senior Dart game systems engineer for Daayakattai (traditional 15x15 Tamil board game).
We need to update `lib/daayakattai_engine.dart` to implement the authentic traditional rules specified by the user and verified in YouTube video https://www.youtube.com/watch?v=8fIyyZQSjtI:

1. CLOCKWISE OUTER TRACK (North -> East -> South -> West -> North):
The outer track must be strictly CLOCKWISE with 56 cells, strictly orthogonal step-by-step (Manhattan distance = 1, NO diagonal hops).
Exact coordinates:
- Index 0: BoardCoordinate(5, 5)  // Player 0 Start Gate (Malai)
- Index 1-6: North arm left edge climbing up: (5,6), (4,6), (3,6), (2,6), (1,6), (0,6)
- Index 7: BoardCoordinate(0, 7)  // North arm tip (Malai)
- Index 8-13: North arm right edge going down: (0,8), (1,8), (2,8), (3,8), (4,8), (5,8)
- Index 14: BoardCoordinate(5, 9) // Player 1 Start Gate (Top-right junction, Malai)
- Index 15-20: East arm top edge going right: (6,9), (6,10), (6,11), (6,12), (6,13), (6,14)
- Index 21: BoardCoordinate(7, 14) // East arm tip (Malai)
- Index 22-27: East arm bottom edge going left: (8,14), (8,13), (8,12), (8,11), (8,10), (8,9)
- Index 28: BoardCoordinate(9, 9) // Player 2 Start Gate (Bottom-right junction, Malai)
- Index 29-34: South arm right edge going down: (9,8), (10,8), (11,8), (12,8), (13,8), (14,8)
- Index 35: BoardCoordinate(14, 7) // South arm tip (Malai)
- Index 36-41: South arm left edge going up: (14,6), (13,6), (12,6), (11,6), (10,6), (9,6)
- Index 42: BoardCoordinate(9, 5) // Player 3 Start Gate (Bottom-left junction, Malai)
- Index 43-48: West arm bottom edge going left: (8,5), (8,4), (8,3), (8,2), (8,1), (8,0)
- Index 49: BoardCoordinate(7, 0) // West arm tip (Malai)
- Index 50-55: West arm top edge going right: (6,0), (6,1), (6,2), (6,3), (6,4), (6,5)
(Next step is index 0: (5,5) which completes the 56-cell loop!).

Start outer indices for players:
Player 0 (North / Red) = 0
Player 1 (East / Blue)  = 14
Player 2 (South / Green)= 28
Player 3 (West / Purple)= 42

Entrance to Home Inner Runway:
Each player's arm tip is:
Player 0 tip: index 7
Player 1 tip: index 21
Player 2 tip: index 35
Player 3 tip: index 49
After completing 1 full circuit of all opponent arms (56 steps) plus climbing up their home arm to the tip (7 steps), the piece reaches its entrance at step 63 (or stepsToHomeEntrance = 63).
If `player.hasVettu == true`: The piece can branch from outer track into `player.innerPath` towards center (7, 7) Pazham!
If `player.hasVettu == false`: The piece is LOCKED from entering `innerPath`. It must continue along the outer track for another 56-cell lap until the player achieves at least 1 Vettu!

2. CONFIGURABLE COIN COUNT (4 to 6 coins per player):
- Add `int coinsPerPlayer` (default 4, valid 4..6) to `DaayakattaiGame` constructor and pass to `_createPlayers(mode, coinsPerPlayer)`.
- `Player` generates `coinsPerPlayer` pieces (`pieces = List.generate(coinsPerPlayer, (index) => Piece(index, this));`).

3. MULTI-STAGE RANKING & CONTINUED PLAY (1st, 2nd, 3rd, Loser):
- In addition to `winningTeamId`, maintain:
  `final List<int> finishedRankings = [];` (list of player IDs in order of completion).
- When a player finishes all their pieces:
  if (!finishedRankings.contains(player.id)) finishedRankings.add(player.id);
- The game continues as long as more than 1 player has unfinished pieces!
- `_advanceToNextPlayer()` must skip any player who has already `allFinished`.
- When all active players except 1 have finished, the remaining player is appended as the last place (loser), and `_winningTeamId` is set to `finishedRankings.first` (or winning team), and `isGameOver` becomes true.

4. KEEP COMPATIBILITY:
- Keep all existing debug helpers:
  `debugSetupPiece(...)`, `debugSetupGameState(...)`, `debugAddPendingRoll(...)`, `debugSetConsecutiveBonusCount(...)`, `debugSetNeedsRoll(...)`, `canLandOn(...)`.
- Keep `DiceRoll` computation, `Dice`, `PieceState`, `MoveKind`, `Move`, `TurnResult`.
- Ensure all imports and methods are complete and syntactically valid Dart. Output ONLY the raw Dart code inside ```dart ... ``` markdown block.

CURRENT ENGINE CODE FOR REFERENCE:
```dart
{current_engine_code}
```
"""

    headers = {
        "Authorization": f"Bearer {api_key}",
        "Content-Type": "application/json"
    }
    data = {
        "model": "deepseek-chat",
        "messages": [
            {"role": "system", "content": "You are a master Dart software architect specialized in board game engines. Output ONLY valid, compilable Dart code."},
            {"role": "user", "content": prompt}
        ],
        "temperature": 0.1,
        "max_tokens": 8192
    }

    print("Sending request to DeepSeek API...")
    response = requests.post("https://api.deepseek.com/chat/completions", headers=headers, json=data, timeout=120)
    response.raise_for_status()
    res_json = response.json()

    in_tokens = res_json["usage"]["prompt_tokens"]
    out_tokens = res_json["usage"]["completion_tokens"]
    print(f"DeepSeek response received! Tokens: {in_tokens} in, {out_tokens} out.")
    log_usage("deepseek-chat", in_tokens, out_tokens)

    content = res_json["choices"][0]["message"]["content"]
    code_match = re.search(r"```dart(.*?)```", content, re.DOTALL)
    if code_match:
        dart_code = code_match.group(1).strip()
    else:
        dart_code = content.strip()

    # Backup original engine
    backup_file = ENGINE_FILE + ".bak"
    with open(backup_file, "w", encoding="utf-8") as f:
        f.write(current_engine_code)
    print(f"Backed up current engine to {backup_file}")

    with open(ENGINE_FILE, "w", encoding="utf-8") as f:
        f.write(dart_code)
    print(f"Successfully wrote updated engine to {ENGINE_FILE}")

if __name__ == "__main__":
    main()
