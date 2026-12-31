import os
import sys
import json
import re
import requests
from datetime import datetime

ROOT_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KEY_FILE = os.path.join(ROOT_DIR, "deepseek api")
BOARD_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "daayakattai_board.dart")
SETUP_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "screens", "game_setup_screen.dart")
USAGE_LOG = os.path.join(ROOT_DIR, "docs", "api_usage_log.md")
BUILD_LOG = os.path.join(ROOT_DIR, "logs", "build_log.jsonl")

def get_deepseek_key():
    if os.environ.get("DEEPSEEK_API_KEY"):
        return os.environ.get("DEEPSEEK_API_KEY")
    if os.path.exists(KEY_FILE):
        with open(KEY_FILE, "r", encoding="utf-8") as f:
            return f.read().strip()
    return None

def log_api_usage(model, in_tokens, out_tokens):
    cost = (in_tokens * 0.55 + out_tokens * 2.19) / 1000000.0
    now = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    os.makedirs(os.path.dirname(USAGE_LOG), exist_ok=True)
    with open(USAGE_LOG, "a", encoding="utf-8") as f:
        f.write(f"| {now} | DeepSeek | {model} | {in_tokens} | {out_tokens} | ${cost:.6f} |\n")
    
    os.makedirs(os.path.dirname(BUILD_LOG), exist_ok=True)
    log_entry = {
        "timestamp": now,
        "phase": "DEEPSEEK_4_1_PRO_UI_REFINEMENT",
        "script": "deepseek_v4_pro_ui_refine.py",
        "action": "UI_POLISH",
        "model": model,
        "input_tokens": in_tokens,
        "output_tokens": out_tokens,
        "details": "DeepSeek 4.1 Pro enhanced game board console, responsive layout, and heritage lobby aesthetics"
    }
    with open(BUILD_LOG, "a", encoding="utf-8") as f:
        f.write(json.dumps(log_entry) + "\n")

def call_deepseek_v4_pro(prompt, system_prompt="You are DeepSeek 4.1 Pro, the world-class Dart & Flutter game UI systems engineer."):
    api_key = get_deepseek_key()
    if not api_key:
        print("ERROR: No DeepSeek API key found.")
        sys.exit(1)
    
    headers = {
        "Authorization": f"Bearer {api_key}",
        "Content-Type": "application/json"
    }
    data = {
        "model": "deepseek-v4-pro",
        "messages": [
            {"role": "system", "content": system_prompt + " Keep reasoning brief and concise so full code fits comfortably within token limits. Directly produce the Dart implementation."},
            {"role": "user", "content": prompt}
        ],
        "max_tokens": 16000
    }
    
    print(f"Calling DeepSeek 4.1 Pro (model: deepseek-v4-pro)...")
    res = requests.post("https://api.deepseek.com/chat/completions", headers=headers, json=data, timeout=300)
    if res.status_code != 200:
        print(f"ERROR: DeepSeek API returned status {res.status_code}: {res.text}")
        sys.exit(1)
    
    result = res.json()
    choice = result["choices"][0]["message"]
    finish_reason = result["choices"][0].get("finish_reason", "unknown")
    reasoning = choice.get("reasoning_content", "")
    content = choice.get("content", "")
    usage = result.get("usage", {})
    in_tokens = usage.get("prompt_tokens", 0)
    out_tokens = usage.get("completion_tokens", 0)
    
    print(f"DeepSeek 4.1 Pro finished! finish_reason: {finish_reason}, Input: {in_tokens}, Output: {out_tokens}, Content len: {len(content)}")
    if reasoning:
        print(f"Reasoning summary (first 300 chars): {reasoning[:300]}...")
    
    log_api_usage("deepseek-v4-pro", in_tokens, out_tokens)
    return content

def extract_code_block(text, lang="dart"):
    pattern = rf"```{lang}\s*(.*?)\s*```"
    match = re.search(pattern, text, re.DOTALL)
    if match:
        return match.group(1).strip()
    # fallback to any code block
    pattern_generic = r"```\s*(.*?)\s*```"
    match = re.search(pattern_generic, text, re.DOTALL)
    if match:
        return match.group(1).strip()
    return text.strip()

def main():
    print("=== DeepSeek 4.1 Pro UI Implementation Pipeline ===")
    
    # 1. Read existing daayakattai_board.dart
    with open(BOARD_FILE, "r", encoding="utf-8") as f:
        board_code = f.read()

    # Extract _buildWideLayout, _buildCompactLayout, _buildDiceSection, _buildTurnCard, _buildScoreAndRankingsCard
    batches = [
        {
            "name": "Layout Containers",
            "prompt": """You are DeepSeek 4.1 Pro (`deepseek-v4-pro`). Implement the two core layout methods for `_DaayakattaiBoardState` in `daayakattai_board.dart`:
1. `Widget _buildWideLayout(BuildContext context, BoxConstraints constraints)`
   - Used when screen width >= 720 (desktop / tablet).
   - Board on left in Expanded Center with 12px padding.
   - Right companion sidebar (width: 380) styled as an authentic Chettinad Teak and Brass Console (#241007 background, brass gold border #E5B73B with 0.85 opacity, soft drop shadow).
   - In the sidebar: Column with _buildTopHeaderRow(isCompact: false), const SizedBox(height: 12), _buildTurnAndRollBankBar(), const SizedBox(height: 12), _buildDiceSection(compact: false), const SizedBox(height: 12), and Expanded(child: _buildScoreAndRankingsCard()).
2. `Widget _buildCompactLayout(BuildContext context, BoxConstraints constraints)`
   - Used when screen width < 720 (mobile).
   - Column with:
     - _buildCompactTopBar()
     - if (_game.pendingRolls.isNotEmpty) _buildRollBankHorizontal()
     - Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 2.0), child: _buildBoardCanvas()))
     - _buildDiceSection(compact: true)
   - Zero horizontal overflow, clean zero dead-space layout.

Output ONLY valid Dart code enclosed in ```dart ... ```."""
        },
        {
            "name": "Header & Top Bars",
            "prompt": """You are DeepSeek 4.1 Pro (`deepseek-v4-pro`). Implement the top navigation and status bars for `_DaayakattaiBoardState`:
1. `Widget _buildTopHeaderRow({required bool isCompact})`
   - Desktop sidebar header.
   - Row with Title '🎲 Daayakattai • தாயம்' (bold gold #E5B73B, size 16, Expanded/ellipsis), and reset IconButton with tooltip.
   - Below it: Wrap of game mode chip ('🚀 CASUAL' / '🏛️ TRAD' toggle for _game.casualDeployMode), language toggle ('தமிழ் (TML)' / 'English (ENG)'), scenario tester button (_showScenarioTester), and share invite button (DaayakattaiShareService.shareGameInvite).
2. `Widget _buildCompactTopBar()`
   - Mobile top header bar.
   - Compact height, background #241007, bottom border #D4AF37 with 0.3 alpha.
   - Row with:
     - Circular player badge (size 30, background _teamColor(currentPlayer.teamId), border #E5B73B, text 'P${currentPlayer.id + 1}').
     - Expanded column with Player name + direction ('Player 1 (North)'), and subtitle with action instruction ('🎲 Roll Dice' or '🎯 Select Coin').
     - Reset button, Share button, Language toggle chip.
   - Strictly prevent any horizontal overflow using Expanded and TextOverflow.ellipsis.

Output ONLY valid Dart code enclosed in ```dart ... ```."""
        },
        {
            "name": "Dice & Rolls",
            "prompt": """You are DeepSeek 4.1 Pro (`deepseek-v4-pro`). Implement the dice and roll bank widgets for `_DaayakattaiBoardState`:
1. `Widget _buildDiceSection({required bool compact})`
   - canRoll = _game.needsRoll && !_isDiceRolling && !_moveController.isAnimating.
   - When compact is true:
     - Container with teak background (#241007), top brass border (#D4AF37 with 0.3 alpha).
     - DiceAnimationWidget centered (width 320, height 95, rollValue: _game.currentRoll?.value ?? 0, die1: _die1, die2: _die2, isRolling: _isDiceRolling, canRoll: canRoll, onTap: _rollDice, onAnimationComplete: _handleDiceAnimationComplete).
     - Full-width roll button (width 320, height 44) with gold background #E5B73B, dark text #1B0E07, casino icon, and label ('🎲 உருள்கிறது...' if rolling, else (_selectedLanguage == Language.tamil ? 'தாயம் எறி • Roll' : 'Roll Dice')).
   - When compact is false (desktop):
     - DiceAnimationWidget centered (width 310, height 120).
     - Roll button (height 48) with elevation 4 and rounded corners.
2. `Widget _buildRollBankHorizontal()`
   - Horizontal list of pending roll chips (_game.pendingRolls).
   - Gold highlighted border for selected roll (_selectedRollValue == roll.value).
   - Shows roll value and Tamil name (1: 'தாயம்', 2: 'இரண்டு', 3: 'மூன்று', 4: 'நான்கு', 5: 'வைகல்', 6: 'ஆறு', 12: 'பன்னிரண்டு').
   - Disabled appearance when getLegalMoves is empty.

Output ONLY valid Dart code enclosed in ```dart ... ```."""
        },
        {
            "name": "Turn & Standings Console",
            "prompt": """You are DeepSeek 4.1 Pro (`deepseek-v4-pro`). Implement the player turn and standings console for `_DaayakattaiBoardState`:
1. `Widget _buildTurnAndRollBankBar()`
   - Elegant player status card (#2B0A0A raw silk maroon background, #D9A843 gold border, soft shadow).
   - Avatar circle with glowing ring of currentPlayer's team color.
   - Player name and direction label ('Player 1 (North)').
   - Current turn status text ('🎲 தாயம் எறி / Roll Dice' or '🎯 காயைத் தேர்வு செய் / Select Pawn').
   - Cut bonus badge ('🎉 வெட்டு போனஸ்!') if _game.extraRollGranted is true.
   - If _game.pendingRolls is not empty, horizontal list of selectable roll chips.
2. `Widget _buildScoreAndRankingsCard()`
   - Leaderboard & Career standings card (#1B0E07 background, border #D4AF37 with 0.3 alpha).
   - Header with trophy/leaderboard icon and 'வீரர்கள் நிலை / Status'.
   - List of all players with team color dot, player name (bold if currentPlayer), Vettu (⚔️) capture badge if player.hasVettu is true, and finished coins counter ('$finishedCount / $totalCoins 🏆').

Output ONLY valid Dart code enclosed in ```dart ... ```."""
        }
    ]

    combined_code = []
    for batch in batches:
        print(f"\n--- Running DeepSeek 4.1 Pro Batch: {batch['name']} ---")
        out = call_deepseek_v4_pro(batch['prompt'])
        code = extract_code_block(out, "dart")
        combined_code.append(f"// ==================== DeepSeek 4.1 Pro: {batch['name']} ====================\n" + code)

    full_output = "\n\n".join(combined_code)
    output_file = os.path.join(ROOT_DIR, "scripts", "deepseek_v4_pro_generated_ui.dart")
    with open(output_file, "w", encoding="utf-8") as f:
        f.write(full_output)
    print(f"\n[SUCCESS] Successfully saved all DeepSeek 4.1 Pro generated UI widgets to: {output_file}")

if __name__ == "__main__":
    main()
