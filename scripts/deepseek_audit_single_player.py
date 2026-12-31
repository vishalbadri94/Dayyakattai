"""
Audit single player and NPC execution flow using DeepSeek.
"""
import os, sys, json
from openai import OpenAI

ROOT_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KEY_FILE = os.path.join(ROOT_DIR, "deepseek api")
BOARD_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "daayakattai_board.dart")
ENGINE_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "daayakattai_engine.dart")
NPC_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "services", "npc_player_service.dart")

with open(KEY_FILE, encoding="utf-8") as f:
    api_key = f.read().strip()

client = OpenAI(api_key=api_key, base_url="https://api.deepseek.com")

def read_lines(filepath, start, end):
    with open(filepath, encoding="utf-8") as f:
        lines = f.readlines()
    return "".join(lines[start-1:end])

board_npc_snippet = read_lines(BOARD_FILE, 920, 965)
board_move_snippet = read_lines(BOARD_FILE, 2456, 2520)
board_tap_snippet = read_lines(BOARD_FILE, 2680, 2720)
npc_service_snippet = read_lines(NPC_FILE, 20, 85)

prompt = f"""
Audit the following Flutter/Dart code snippets for a 4-player traditional Tamil board game (Daayakattai)
specifically for SINGLE PLAYER (1 Human + 3 NPCs).

Snippets:
--- BOARD NPC SCHEDULING ---
{board_npc_snippet}

--- BOARD MOVE EXECUTION & STATUS ---
{board_move_snippet}

--- BOARD EXECUTE MOVE ---
{board_tap_snippet}

--- NPC SERVICE LOOP ---
{npc_service_snippet}

Identify any potential flaws or bugs:
1. Does NPC loop ever stall, deadlock, or freeze when multiple NPCs take consecutive turns?
2. How is roll consumption handled between move.rollValue and consumedRollValue in applyMove? Notice line 2462: `_game.applyMove(_pendingMove!, consumedRollValue: _selectedRollValue);` vs what was passed in `_executeMove`.
3. What happens when an NPC rolls 1, 5, 6, 12 (bonus rolls)? Does _scheduleNpcAction handle consecutive bonus rolls?
4. What happens when an NPC has no legal moves (skipping)?
5. What happens when human player completes turn - does NPC start promptly?

Provide concrete, minimal code fixes for any discovered issues.
"""

print("Calling DeepSeek (deepseek-chat) for single player audit...")
resp = client.chat.completions.create(
    model="deepseek-chat",
    messages=[
        {"role": "system", "content": "You are a senior Flutter and game engine architect specializing in robust state machines, AI turn loops, and bug prevention."},
        {"role": "user", "content": prompt}
    ],
    temperature=0.1,
    max_tokens=4000
)

content = resp.choices[0].message.content
print("\n=== DEEPSEEK AUDIT REPORT ===\n")
print(content[:1500])

with open(os.path.join(ROOT_DIR, "docs", "deepseek_single_player_audit.md"), "w", encoding="utf-8") as f:
    f.write(content)
print("\nSaved report to docs/deepseek_single_player_audit.md")
