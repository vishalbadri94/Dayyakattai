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

video_transcript_file = os.path.join(ROOT_DIR, "docs", "video_transcript.txt")
with open(video_transcript_file, "r", encoding="utf-8") as f:
    transcript = f.read()

prompt = f"""
You are the world's leading authority on traditional South Indian Tamil board games, specifically Daayakattai (also known as Thanjavur Kattam, Dhayam, Dayakattai, Chaupat/Chausar variation played on a 15x15 cruciform cloth/wood board with cowrie shells or brass dice sticks).

The user has tested the app and given this urgent, direct feedback:
"the movement is completely off. now i just put 4 as the dice value but it moved so many steps and also had diagonal movements which is not correct. the purple color coins are not shown proper color and it looks like red again. the movement is only one direction. do you know the rules of the game properly"
"fix all the movememt logic via deepseek'"

Here is the transcript of an authentic game explanation of Thanjavur Kattam (Daayakattai):
--- TRANSCRIPT START ---
{transcript}
--- TRANSCRIPT END ---

Please deeply analyze the authentic rules, geometry, and movement logic of 15x15 Daayakattai:
1. TRACK GEOMETRY & DIRECTIONS:
   - What is the exact path of pieces around the board?
   - What did the user mean by "the movement is only one direction. do you know the rules of the game properly"?
     In Daayakattai:
     - Outer track direction (anti-clockwise or clockwise?)
     - Inner track direction (Does it change/reverse direction? E.g., outer anti-clockwise, inner clockwise? Or does it turn inward into the home column?)
     - How does a coin move around the arms?
   - Crucially: On a 15x15 grid:
     North arm: rows 0-5, cols 6-8 (3 columns, 6 rows).
     South arm: rows 9-14, cols 6-8.
     West arm: rows 6-8, cols 0-5.
     East arm: rows 6-8, cols 9-14.
     Center (Pazham / Home): rows 6-8, cols 6-8 (3x3).
     How does the outer track connect the arms without ANY diagonal movement (every step must have Manhattan distance = 1: |dx| + |dy| == 1)?
     What are the 4 corner cells at the arm junctions? (5,5), (5,9), (9,9), (9,5). Are they included in the track?

2. STARTING GATES & DEPLOYMENT:
   - Where do Player 0 (North / Red), Player 1 (East / Blue), Player 2 (South / Green), Player 3 (West / Purple) deploy onto the board?
   - What roll is required to deploy? (1 / Dhayam, or 1 and 5 / Vaigal)

3. CAPTURE (VETTU) & INNER PATH ENTRY:
   - When can a piece enter the inner track towards the center (7, 7)?
   - Explain the Vettu requirement (must have cut at least 1 opponent piece).
   - What if a piece reaches its gate without a cut?
   - When it enters the inner path, what path does it take to reach the center (7, 7)?

4. CODE DELIVERABLE:
   Provide the exact, complete, bulletproof Dart code for:
   - `BoardCoordinate`
   - `Board` class:
     - `static const List<BoardCoordinate> outerTrack`: list of exact coordinates where consecutive elements strictly satisfy |dx| + |dy| == 1.
     - `static const List<int> startOuterIndices`
     - `static final Set<BoardCoordinate> malaiCells` (safe cells / crosses)
     - `static const List<List<BoardCoordinate>> innerPaths` for all 4 players
   - Detailed explanation of the direction logic and how the engine enforces it.

Be mathematically exact. Verify every coordinate pair.
"""

print("Sending deep reasoning request to deepseek-reasoner (R1)...")
headers = {
    "Authorization": f"Bearer {api_key}",
    "Content-Type": "application/json"
}
data = {
    "model": "deepseek-reasoner",
    "messages": [
        {"role": "system", "content": "You are the world's master Daayakattai game arbiter and mathematical software architect. Output clear reasoning followed by the exact Dart code."},
        {"role": "user", "content": prompt}
    ]
}

response = requests.post("https://api.deepseek.com/chat/completions", headers=headers, json=data)
response.raise_for_status()
resp_json = response.json()
reasoning = resp_json["choices"][0]["message"].get("reasoning_content", "")
content = resp_json["choices"][0]["message"]["content"]

output_file = os.path.join(ROOT_DIR, "docs", "deepseek_movement_rules_solution.md")
with open(output_file, "w", encoding="utf-8") as f:
    f.write("# DeepSeek-R1 Daayakattai Movement Rules Solution\n\n")
    if reasoning:
        f.write("## Reasoning\n\n")
        f.write(reasoning)
        f.write("\n\n---\n\n")
    f.write("## Solution\n\n")
    f.write(content)

print(f"DeepSeek-R1 response saved to {output_file}")
