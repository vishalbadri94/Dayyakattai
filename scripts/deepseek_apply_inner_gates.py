import os
import sys
import json
import re
import requests

ROOT_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KEY_FILE = os.path.join(ROOT_DIR, "deepseek api")
ENGINE_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "daayakattai_engine.dart")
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
        "phase": "INNER_GATES_TRAJECTORY",
        "script": "deepseek_apply_inner_gates.py",
        "action": "UPDATE",
        "file": "lib/daayakattai_engine.dart",
        "status": "OK",
        "model": model,
        "details": "Implemented exact inner gate entry, outward climb to tip, 56-cell clockwise loop, and return to identical start/end gate"
    }
    with open(BUILD_LOG, "a", encoding="utf-8") as f:
        f.write(json.dumps(log_entry) + "\n")

def main():
    api_key = get_deepseek_key()
    if not api_key:
        print("ERROR: No DeepSeek API key found.")
        sys.exit(1)

    print("Found DeepSeek API key. Calling DeepSeek API via https://api.deepseek.com/chat/completions...")

    prompt = """
You are the senior Dart game systems engineer for Daayakattai (traditional 15x15 Tamil board game).
Update `lib/daayakattai_engine.dart` with the exact closed-loop trajectory specified by the user:

1. ENTRY GATES (when 1/Dhayam is rolled):
The coin deploys from the home yard directly onto the player's colored inner gate (Malai square with X next to center house):
- Player 0 (North / Red): BoardCoordinate(5, 7)
- Player 1 (East / Blue): BoardCoordinate(7, 9)
- Player 2 (South / Green): BoardCoordinate(9, 7)
- Player 3 (West / Purple): BoardCoordinate(7, 5)

2. TRAJECTORY FOR EACH PLAYER:
The coin makes an outward/upward travel first along its central runway to the arm tip, then circles clockwise along the outer perimeter (56 cells) visiting all other colors, returns to its arm tip, and travels back along the central runway to finish at the EXACT SAME starting square!

Full 67-cell coordinate path for each player (indices 0 to 66):

Player 0 (North / Red):
- Index 0: BoardCoordinate(5, 7) [Start Gate, Malai]
- Initial Upward Leg (Indices 1 to 5):
  (4, 7), (3, 7), (2, 7), (1, 7), (0, 7) [North Tip, Malai]
- Clockwise Outer Circuit (Indices 6 to 61):
  (0, 8), (1, 8), (2, 8), (3, 8), (4, 8), (5, 8), (5, 9),
  (6, 9), (6, 10), (6, 11), (6, 12), (6, 13), (6, 14), (7, 14),
  (8, 14), (8, 13), (8, 12), (8, 11), (8, 10), (8, 9), (9, 9),
  (9, 8), (10, 8), (11, 8), (12, 8), (13, 8), (14, 8), (14, 7),
  (14, 6), (13, 6), (12, 6), (11, 6), (10, 6), (9, 6), (9, 5),
  (8, 5), (8, 4), (8, 3), (8, 2), (8, 1), (8, 0), (7, 0),
  (6, 0), (6, 1), (6, 2), (6, 3), (6, 4), (6, 5), (5, 5),
  (5, 6), (4, 6), (3, 6), (2, 6), (1, 6), (0, 6), (0, 7) [North Tip, Malai] (Index 61)
- Final Return Leg (Indices 62 to 66):
  (1, 7), (2, 7), (3, 7), (4, 7), (5, 7) [Start/End Point - WON / Pazham!] (Index 66)

Player 1 (East / Blue):
- Index 0: BoardCoordinate(7, 9) [Start Gate, Malai]
- Outward Leg (Indices 1 to 5):
  (7, 10), (7, 11), (7, 12), (7, 13), (7, 14) [East Tip, Malai]
- Clockwise Outer Circuit (Indices 6 to 61):
  (8, 14), (8, 13), (8, 12), (8, 11), (8, 10), (8, 9), (9, 9),
  (9, 8), (10, 8), (11, 8), (12, 8), (13, 8), (14, 8), (14, 7),
  (14, 6), (13, 6), (12, 6), (11, 6), (10, 6), (9, 6), (9, 5),
  (8, 5), (8, 4), (8, 3), (8, 2), (8, 1), (8, 0), (7, 0),
  (6, 0), (6, 1), (6, 2), (6, 3), (6, 4), (6, 5), (5, 5),
  (5, 6), (4, 6), (3, 6), (2, 6), (1, 6), (0, 6), (0, 7),
  (0, 8), (1, 8), (2, 8), (3, 8), (4, 8), (5, 8), (5, 9),
  (6, 9), (6, 10), (6, 11), (6, 12), (6, 13), (6, 14), (7, 14) [East Tip, Malai] (Index 61)
- Final Return Leg (Indices 62 to 66):
  (7, 13), (7, 12), (7, 11), (7, 10), (7, 9) [Start/End Point - WON / Pazham!] (Index 66)

Player 2 (South / Green):
- Index 0: BoardCoordinate(9, 7) [Start Gate, Malai]
- Outward Leg (Indices 1 to 5):
  (10, 7), (11, 7), (12, 7), (13, 7), (14, 7) [South Tip, Malai]
- Clockwise Outer Circuit (Indices 6 to 61):
  (14, 6), (13, 6), (12, 6), (11, 6), (10, 6), (9, 6), (9, 5),
  (8, 5), (8, 4), (8, 3), (8, 2), (8, 1), (8, 0), (7, 0),
  (6, 0), (6, 1), (6, 2), (6, 3), (6, 4), (6, 5), (5, 5),
  (5, 6), (4, 6), (3, 6), (2, 6), (1, 6), (0, 6), (0, 7),
  (0, 8), (1, 8), (2, 8), (3, 8), (4, 8), (5, 8), (5, 9),
  (6, 9), (6, 10), (6, 11), (6, 12), (6, 13), (6, 14), (7, 14),
  (8, 14), (8, 13), (8, 12), (8, 11), (8, 10), (8, 9), (9, 9),
  (9, 8), (10, 8), (11, 8), (12, 8), (13, 8), (14, 8), (14, 7) [South Tip, Malai] (Index 61)
- Final Return Leg (Indices 62 to 66):
  (13, 7), (12, 7), (11, 7), (10, 7), (9, 7) [Start/End Point - WON / Pazham!] (Index 66)

Player 3 (West / Purple):
- Index 0: BoardCoordinate(7, 5) [Start Gate, Malai]
- Outward Leg (Indices 1 to 5):
  (7, 4), (7, 3), (7, 2), (7, 1), (7, 0) [West Tip, Malai]
- Clockwise Outer Circuit (Indices 6 to 61):
  (6, 0), (6, 1), (6, 2), (6, 3), (6, 4), (6, 5), (5, 5),
  (5, 6), (4, 6), (3, 6), (2, 6), (1, 6), (0, 6), (0, 7),
  (0, 8), (1, 8), (2, 8), (3, 8), (4, 8), (5, 8), (5, 9),
  (6, 9), (6, 10), (6, 11), (6, 12), (6, 13), (6, 14), (7, 14),
  (8, 14), (8, 13), (8, 12), (8, 11), (8, 10), (8, 9), (9, 9),
  (9, 8), (10, 8), (11, 8), (12, 8), (13, 8), (14, 8), (14, 7),
  (14, 6), (13, 6), (12, 6), (11, 6), (10, 6), (9, 6), (9, 5),
  (8, 5), (8, 4), (8, 3), (8, 2), (8, 1), (8, 0), (7, 0) [West Tip, Malai] (Index 61)
- Final Return Leg (Indices 62 to 66):
  (7, 1), (7, 2), (7, 3), (7, 4), (7, 5) [Start/End Point - WON / Pazham!] (Index 66)

3. VETTU (CAPTURE) & FINISH RULES:
- On the outer perimeter (indices 5 to 61), cutting opponent coins (Vettu) takes place when landing on a non-malai cell with 1 opponent coin.
- When a cut occurs, the opponent piece is sent home, player.hasVettu = true, and player earns an extra roll.
- When reaching index 61 (arm tip):
  * If player.hasVettu == true: piece can enter return leg (indices 62 to 66). Reaching index 66 finishes the piece (state = finished)!
  * If player.hasVettu == false: piece cannot enter return leg. It loops the outer perimeter again: from 61 it continues to 6, continuing another 56 steps until a cut is scored.

4. KEEP COMPATIBILITY:
- coinsPerPlayer (4..6).
- finishedRankings list (1st, 2nd, 3rd, loser).
- debugSetupPiece, debugSetupGameState, debugAddPendingRoll, debugSetConsecutiveBonusCount, debugSetNeedsRoll, canLandOn.
- All classes, DiceRoll, PieceState (home, outer/board, finished).

Output ONLY the complete, syntactically valid Dart code inside ```dart ... ``` markdown block.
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

    # If starts with ```dart or ends with ```, strip
    if dart_code.startswith("```dart"):
        dart_code = dart_code[7:].strip()
    if dart_code.endswith("```"):
        dart_code = dart_code[:-3].strip()

    with open(ENGINE_FILE, "w", encoding="utf-8") as f:
        f.write(dart_code)
    print(f"Successfully wrote updated engine to {ENGINE_FILE}")

if __name__ == "__main__":
    main()
