import os
import sys
import json
import requests
import subprocess
import re

ROOT_DIR = r"c:\Users\visha\Desktop\Dayyakattai"
KEY_FILE = os.path.join(ROOT_DIR, "deepseek api")
TELEMETRY_FILE = os.path.join(ROOT_DIR, "scripts", "simulation_telemetry.json")
REPORT_FILE = os.path.join(ROOT_DIR, "docs", "deepseek_step_simulation_report.md")

with open(KEY_FILE, "r") as f:
    api_key = f.read().strip()

with open(TELEMETRY_FILE, "r", encoding="utf-8") as f:
    telemetry_data = json.load(f)

print(f"Loaded {len(telemetry_data)} simulation steps from telemetry.")

# Format steps for DeepSeek review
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

Here is the complete chronological telemetry log of a multi-turn, multi-phase game simulation exercising all core game systems:
{all_steps_text}

For EACH of the 12 steps in this simulation, provide a thorough audit with:
1. **Rule Conformance**: Verify that the action and state transition strictly adhere to authentic Daayakattai rules:
   - Deployment: requiring 1 (Thayam).
   - Roll Bank: bonus roll accumulation (1, 5) and arbitrary consumption.
   - Track Motion: valid outer track progression.
   - Vettu (Capture): landing on an enemy piece on a non-safe cell sending them home, granting extra roll, unlocking hasVettu.
   - Gate & Inner Path: gate entry blocked when hasVettu=false, permitted when hasVettu=true.
   - Center Pazham Finishing: landing in center (7, 7).
   - 3-Strike Forfeiture: three consecutive bonus rolls forfeiting turn.
2. **Motion & Waypoint Integrity**:
   - Verify that the waypoints follow the authentic 15x15 cruciform track geometry.
   - Verify that the number of waypoints matches the roll value consumed.
   - Verify that pieces hop cell-by-cell without skipping or diagonal shortcuts.
3. **Step Verdict**: Explicitly state **PASS** or **FAIL** for each step with technical justification.

Conclude with an **Overall Simulation Verdict** and summary of engine & motion fidelity.
Output the full report in clean GitHub markdown format.
"""

print("Sending simulation telemetry to DeepSeek for step-by-step audit...")
headers = {
    "Authorization": f"Bearer {api_key}",
    "Content-Type": "application/json"
}
data = {
    "model": "deepseek-chat",
    "messages": [
        {"role": "system", "content": "You are a master board game auditor and Flutter physics motion expert."},
        {"role": "user", "content": prompt}
    ],
    "temperature": 0.1
}

response = requests.post("https://api.deepseek.com/chat/completions", headers=headers, json=data)
response.raise_for_status()
report_content = response.json()["choices"][0]["message"]["content"]

os.makedirs(os.path.dirname(REPORT_FILE), exist_ok=True)
with open(REPORT_FILE, "w", encoding="utf-8") as f:
    f.write(report_content)

print(f"DeepSeek Step Simulation Report saved to {REPORT_FILE} ({len(report_content)} bytes).")
print("\n" + "="*80)
print("DEEPSEEK STEP SIMULATION SUMMARY:")
print("="*80)
print(report_content[:1500] + "\n... [Report continues in docs/deepseek_step_simulation_report.md]")
