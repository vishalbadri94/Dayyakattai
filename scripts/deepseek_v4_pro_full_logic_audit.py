import os
import sys
import json
import requests
from datetime import datetime

ROOT_DIR = r"c:\Users\visha\Desktop\Dayyakattai"
KEY_FILE = os.path.join(ROOT_DIR, "deepseek api")
REPORT_FILE = os.path.join(ROOT_DIR, "docs", "deepseek_v4_pro_logic_alignment_report.md")
USAGE_LOG = os.path.join(ROOT_DIR, "docs", "api_usage_log.md")
BUILD_LOG = os.path.join(ROOT_DIR, "logs", "build_log.jsonl")

ENGINE_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "daayakattai_engine.dart")
BOARD_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "daayakattai_board.dart")

def get_deepseek_key():
    if os.environ.get("DEEPSEEK_API_KEY"):
        return os.environ.get("DEEPSEEK_API_KEY").strip()
    if os.path.exists(KEY_FILE):
        with open(KEY_FILE, "r", encoding="utf-8") as f:
            return f.read().strip()
    return None

def log_api_usage(model, in_tokens, out_tokens, action="FULL_LOGIC_ALIGNMENT_AUDIT"):
    cost = (in_tokens * 0.55 + out_tokens * 2.19) / 1000000.0
    now = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    os.makedirs(os.path.dirname(USAGE_LOG), exist_ok=True)
    with open(USAGE_LOG, "a", encoding="utf-8") as f:
        f.write(f"| {now} | DeepSeek | {model} | {in_tokens} | {out_tokens} | ${cost:.6f} |\n")
    
    os.makedirs(os.path.dirname(BUILD_LOG), exist_ok=True)
    log_entry = {
        "timestamp": now,
        "phase": "FULL_LOGIC_ALIGNMENT_AUDIT",
        "script": "deepseek_v4_pro_full_logic_audit.py",
        "action": action,
        "model": model,
        "input_tokens": in_tokens,
        "output_tokens": out_tokens,
        "details": f"DeepSeek 4.1 Pro audited game logic alignment from basics across engine and UI ({action})"
    }
    with open(BUILD_LOG, "a", encoding="utf-8") as f:
        f.write(json.dumps(log_entry) + "\n")

def read_file(path, max_chars=40000):
    try:
        with open(path, "r", encoding="utf-8") as f:
            content = f.read()
            if len(content) > max_chars:
                return content[:max_chars] + "\n...[truncated]..."
            return content
    except Exception as e:
        return f"[Error reading {path}: {e}]"

def call_deepseek_v4_pro(prompt, system_prompt):
    api_key = get_deepseek_key()
    if not api_key:
        print("ERROR: No DeepSeek API key found.")
        sys.exit(1)

    headers = {
        "Authorization": f"Bearer {api_key}",
        "Content-Type": "application/json"
    }

    models_to_try = ["deepseek-v4-pro", "deepseek-flash"]

    for model_name in models_to_try:
        print(f"Calling DeepSeek model '{model_name}'...")
        payload = {
            "model": model_name,
            "messages": [
                {"role": "system", "content": system_prompt},
                {"role": "user", "content": prompt}
            ],
            "max_tokens": 24000
        }

        try:
            res = requests.post("https://api.deepseek.com/chat/completions", headers=headers, json=payload, timeout=240)
            if res.status_code == 200:
                result = res.json()
                choice = result["choices"][0]["message"]
                finish_reason = result["choices"][0].get("finish_reason", "unknown")
                content = choice.get("content", "").strip()
                reasoning = choice.get("reasoning_content", "").strip()
                usage = result.get("usage", {})
                in_tokens = usage.get("prompt_tokens", 0)
                out_tokens = usage.get("completion_tokens", 0)

                print(f"[STATUS] finish_reason={finish_reason}, content_len={len(content)}, reasoning_len={len(reasoning)}")

                if not content and reasoning:
                    print("[INFO] Content was empty; using reasoning output as report.")
                    content = reasoning

                if content:
                    print(f"[SUCCESS] Model '{model_name}' generated audit! In: {in_tokens}, Out: {out_tokens}")
                    log_api_usage(model_name, in_tokens, out_tokens)
                    return content, model_name
                else:
                    print(f"[WARNING] Model '{model_name}' returned empty text. Trying next...")
            else:
                print(f"[WARNING] Model '{model_name}' returned HTTP {res.status_code}: {res.text}")
        except Exception as e:
            print(f"[WARNING] Exception with '{model_name}': {e}")

    print("ERROR: All models failed.")
    sys.exit(1)

def main():
    print("=================================================================")
    print("  DEEPSEEK 4.1 PRO: FULL GAME LOGIC ALIGNMENT AUDIT (FROM BASICS)")
    print("=================================================================")

    engine_code = read_file(ENGINE_FILE, 35000)
    board_code = read_file(BOARD_FILE, 25000)

    system_prompt = (
        "You are DeepSeek 4.1 Pro (deepseek-v4-pro), the principal board game rules architect and "
        "senior QA systems engineer specializing in traditional Indian games (Tamil Daayakattai / Chaupat / Pachisi). "
        "You provide rigorous, ground-up logic audits with mathematical proofs, line-level code analysis, "
        "and clear PASS / FAIL / BUG / MISALIGNMENT verdicts."
    )

    prompt = f"""
Audit the Daayakattai game implementation from the fundamentals (basics) to the end-to-end integration.
Verify if all game logics are aligned correctly with authentic Tamil Daayakattai rules.

=== THE SOURCE CODE ===
--- daayakattai_engine.dart (Core Rules, Trajectories, Geometry, Turns, Captures, Rankings) ---
{engine_code}

--- daayakattai_board.dart (Excerpts of UI, Move Handling, Turn Controls) ---
{board_code}

=== AUDIT CHECKLIST FROM BASICS ===

1. BOARD GEOMETRY & TRAJECTORY (15x15 Cruciform Chaupat)
   - Layout: 15x15 grid with 4 arms (3 wide, 6 long) and 3x3 center.
   - Start/End Gates: Are the 4 circled Malai gates (North=(5,7), East=(7,9), South=(9,7), West=(7,5)) correct?
   - 5-step outward leg: Does each player climb outward from their start gate to their arm tip correctly?
   - 56-step outer track: Does it traverse clockwise (North -> East -> South -> West -> North)?
     Verify Manhattan distance = 1 for all consecutive steps (no diagonals, no skips).
   - 5-step return leg: Does each player climb inward along the runway to finish at the EXACT SAME starting gate (step 66)?
   - Safe Cells (Malai): Are all 16 Malai cells (4 gates, 4 corner junctions, 4 arm tips, 4+1 center cells) identified and protected from capture?

2. DICE MECHANICS & BONUS TURNS
   - Two 4-sided sticks with values 0, 1, 2, 3:
     0+0=12, 0+1/1+0=1 (Dhayam), combinations for 2, 3, 4, 5 (Vaigal), 6.
     Are the dice combinations and roll distribution authentic?
   - Bonus roll rules: In the engine, `grantsExtra` is true for 1, 5, 6, 12.
     Is granting extra rolls on 1, 5, 6, 12 aligned with authentic Tamil Daayakattai?
   - Three-strike forfeit rule: Does rolling 3 consecutive bonus rolls forfeit the turn immediately, clearing pending rolls?
   - Roll banking: Players roll all bonus rolls first (accumulating rolls in `_pendingRolls`) and then allocate moves to pawns in any order. Is this valid?

3. PAWN DEPLOYMENT (FRICTIONLESS ENTRY)
   - Home pieces deploy on 1 (Dhayam) or 5 (Vaigal) to the start gate.
   - Does a player require 1 (Dhayam) to open the game for their first piece?
   - Is `casualDeployMode` cleanly separated?

4. JODU (PAIR DEFENSE) MECHANICS & BUGS
   - In traditional Daayakattai, two friendly pawns can form a pair (Jodu) on a cell.
   - Look closely at `_canLandOn()` in `daayakattai_engine.dart`:
     ```dart
     if (Board.isMalai(coord)) return true;
     ...
     if (teammatePiecesCount > 0) return false;
     if (opponentPiecesCount >= 2) return false;
     ```
     CRITICAL CHECK: Does `teammatePiecesCount > 0` prevent friendly pawns from EVER landing on each other on regular (non-Malai) cells?
     If so, can a player ever form a Jodu on regular cells? Is this a bug in the Jodu implementation?
   - Can a single enemy pawn cut a Jodu? (The engine checks `opponentPiecesCount >= 2` so it blocks single landing).
   - Can a Jodu move together as a pair? Does the engine support pair movement, or only single piece movement?

5. TACTICAL CAPTURE (VETTU) & INNER TRACK GATING
   - Does landing on an enemy piece on a non-safe cell send it home?
   - Does a cut grant an extra roll immediately (`extraRollGranted`)?
   - Does a cut set `player.hasVettu = true`?
   - Inner track gating: Can a pawn enter the inner return runway without `hasVettu`?
   - If a pawn reaches the gate (step 61) WITHOUT Vettu, does the engine correctly force it to loop around the outer track for another 56-step lap?

6. PAZHAM (WIN) & MULTI-STAGE RANKINGS
   - Exact roll needed to land on step 66 (the start/end gate) to reach Pazham?
   - When all coins (4 or 6) of a player reach Pazham, does it register finishing?
   - Multi-stage rankings: Does it correctly award 1st, 2nd, 3rd, and 4th place?
   - Win condition in team mode (2v2, etc.) vs individual mode.

7. ENGINE vs UI INTEGRATION & DISCREPANCIES
   - Are coordinate lookups and cell highlighting synchronized between `daayakattai_board.dart` and `daayakattai_engine.dart`?
   - Does the UI handle the turn transition cleanly when `applyMove()` returns `turnEnded: true` or `extraRollGranted: true`?
   - Are audio announcements (Tamil/English) and tactile animations triggered on correct events?

=== REQUIRED OUTPUT FORMAT ===
Produce a comprehensive, structured Markdown report:
1. Executive Summary & Production Readiness Grade (PASS / FAIL / WARN)
2. Scorecard Table across all 7 Rule Dimensions
3. Deep-Dive Analysis for each Rule Dimension with Code References
4. Specific Bugs & Misalignments Identified (with Severity: Critical / Major / Minor)
5. Actionable Implementation Plan & Recommended Code Fixes
"""

    report_content, model_used = call_deepseek_v4_pro(prompt, system_prompt)

    with open(REPORT_FILE, "w", encoding="utf-8") as f:
        f.write(f"# Daayakattai Full Game Logic Alignment Audit Report\n")
        f.write(f"**Auditor**: `{model_used}`  \n")
        f.write(f"**Date**: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}  \n\n")
        f.write(report_content)

    print(f"\n[DONE] Full audit report saved to: {REPORT_FILE}")

if __name__ == "__main__":
    main()
