import os
import sys
import json
import requests

ROOT_DIR = r"c:\Users\visha\Desktop\Dayyakattai"
KEY_FILE = os.path.join(ROOT_DIR, "deepseek api")
TELEMETRY_FILE = os.path.join(ROOT_DIR, "docs", "simulation_movement_telemetry.json")
REPORT_FILE = os.path.join(ROOT_DIR, "docs", "simulation_movement_report.md")

with open(KEY_FILE, "r") as f:
    api_key = f.read().strip()

with open(TELEMETRY_FILE, "r", encoding="utf-8") as f:
    telemetry_data = json.load(f)

print(f"Loaded {len(telemetry_data)} simulation steps from telemetry.")

formatted_steps = []
for s in telemetry_data:
    step_str = f"### Step {s['step']}: {s['phase']} — {s['action']}\n"
    step_str += f"- Current Player: Player {s['currentPlayer']} (Team {s['currentPlayerTeam']})\n"
    step_str += f"- Has Vettu: {s['hasVettu']}\n"
    step_str += f"- Needs Roll: {s['needsRoll']}\n"
    step_str += f"- Pending Rolls Bank: {s['pendingRolls']}\n"
    step_str += f"- Note: {s.get('note', 'None')}\n"
    if 'move' in s:
        step_str += f"- Executed Move: pieceId={s['move']['pieceId']}, kind={s['move']['kind']}, target={s['move']['targetIndex']}, rollValue={s['move']['rollValue']}\n"
    if 'waypoints' in s:
        step_str += f"- Motion Waypoints ({s['hopCount']} hops): {s['waypoints']}\n"
    if 'result' in s:
        step_str += f"- Move Result: cutPieces={s['result']['cutPieces']}, extraRollGranted={s['result']['extraRollGranted']}, turnEnded={s['result']['turnEnded']}\n"
    formatted_steps.append(step_str)

all_steps_text = "\n".join(formatted_steps)

prompt = f"""
You are the world's master Game Rules Arbiter and Animation Motion Auditor for the ancient Tamil board game Daayakattai (15x15 cruciform board).

Here is the complete chronological telemetry log of our comprehensive movement simulation exercising all movement types:
{all_steps_text}

For EACH of the steps in this simulation, provide a thorough audit with:
1. **Rule Conformance**: Verify that the action and state transition strictly adhere to authentic Daayakattai rules:
   - Deployment with 1 (Dhayam) and 5 (Vaigal)
   - Outer Track Progression along cruciform corners
   - Vettu (Capture) on cell (6, 14), sending opponent home and unlocking hasVettu
   - Inner Track Entrance with Vettu
   - Pazham Center Finish into (7, 7)
2. **Motion & Waypoint Integrity**:
   - Verify that the waypoints follow the authentic 15x15 cruciform track geometry.
   - Verify that the number of waypoints matches the roll value consumed.
   - Verify that pieces hop cell-by-cell without skipping or diagonal shortcuts.
3. **Step Verdict**: Explicitly state **PASS** or **FAIL** for each step with technical justification.

Conclude with an **Overall Simulation Verdict** and summary of engine & motion fidelity.
Output the full report in clean GitHub markdown format.
"""

print("Sending comprehensive movement telemetry to DeepSeek for audit...")
headers = {
    "Authorization": f"Bearer {api_key}",
    "Content-Type": "application/json"
}
data = {
    "model": "deepseek-chat",
    "messages": [
        {"role": "system", "content": "You are an elite Tamil board game arbiter and mathematical trajectory validator. Output only the markdown report."},
        {"role": "user", "content": prompt}
    ],
    "temperature": 0.1
}

response = requests.post("https://api.deepseek.com/chat/completions", headers=headers, json=data)
response.raise_for_status()
report_md = response.json()["choices"][0]["message"]["content"]

with open(REPORT_FILE, "w", encoding="utf-8") as f:
    f.write(report_md)

print(f"DeepSeek audit report saved to: {REPORT_FILE}")
