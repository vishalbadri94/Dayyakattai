"""
DeepSeek Single Player Orchestrator
Uses DeepSeek Reasoner (R1) and DeepSeek Chat (V3) to audit, diagnose,
and ensure the Daayakattai game is 100% playable in Single Player mode without any errors.
"""
import os, sys, json, subprocess
from openai import OpenAI

ROOT_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KEY_FILE = os.path.join(ROOT_DIR, "deepseek api")
FLUTTER  = r"C:\src\flutter\bin\flutter.bat"
APP_DIR  = os.path.join(ROOT_DIR, "daayakattai_app")

with open(KEY_FILE, encoding="utf-8") as f:
    api_key = f.read().strip()

client = OpenAI(api_key=api_key, base_url="https://api.deepseek.com")

def ask_deepseek(model, system_prompt, user_prompt, max_tokens=4000):
    print(f"Calling DeepSeek ({model})...")
    resp = client.chat.completions.create(
        model=model,
        messages=[
            {"role": "system", "content": system_prompt},
            {"role": "user", "content": user_prompt}
        ],
        temperature=0.1,
        max_tokens=max_tokens
    )
    return resp.choices[0].message.content

def run_flutter_cmd(args):
    print(f"Running flutter {' '.join(args)}...")
    res = subprocess.run([FLUTTER] + args, cwd=APP_DIR, capture_output=True, text=True)
    return res.returncode, res.stdout, res.stderr

print("DeepSeek Single Player Orchestrator initialized.")
