import os
import sys
import json
import re
import requests
from datetime import datetime

ROOT_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KEY_FILE = os.path.join(ROOT_DIR, "deepseek api")
USAGE_LOG = os.path.join(ROOT_DIR, "docs", "api_usage_log.md")
BUILD_LOG = os.path.join(ROOT_DIR, "logs", "build_log.jsonl")

def get_deepseek_key():
    if os.environ.get("DEEPSEEK_API_KEY"):
        return os.environ.get("DEEPSEEK_API_KEY")
    if os.path.exists(KEY_FILE):
        with open(KEY_FILE, "r", encoding="utf-8") as f:
            return f.read().strip()
    return None

def log_api_usage(model, in_tokens, out_tokens, action="RESPONSIVE_MULTI_DEVICE_UI"):
    cost = (in_tokens * 0.55 + out_tokens * 2.19) / 1000000.0
    now = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    os.makedirs(os.path.dirname(USAGE_LOG), exist_ok=True)
    with open(USAGE_LOG, "a", encoding="utf-8") as f:
        f.write(f"| {now} | DeepSeek | {model} | {in_tokens} | {out_tokens} | ${cost:.6f} |\n")
    
    os.makedirs(os.path.dirname(BUILD_LOG), exist_ok=True)
    log_entry = {
        "timestamp": now,
        "phase": "DEEPSEEK_4_1_PRO_RESPONSIVE_MULTI_DEVICE",
        "script": "deepseek_v4_pro_responsive.py",
        "action": action,
        "model": model,
        "input_tokens": in_tokens,
        "output_tokens": out_tokens,
        "details": f"DeepSeek 4.1 Pro generated multi-device responsive layouts for Phone, Tablet, and Desktop ({action})"
    }
    with open(BUILD_LOG, "a", encoding="utf-8") as f:
        f.write(json.dumps(log_entry) + "\n")

def call_deepseek_v4_pro(prompt, system_prompt="You are DeepSeek 4.1 Pro, the premier Flutter & Dart multi-device responsive architecture specialist."):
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
            {"role": "system", "content": system_prompt + " Keep reasoning focused and directly produce complete, high-quality Dart widget methods in ```dart ... ```."},
            {"role": "user", "content": prompt}
        ],
        "max_tokens": 16000
    }
    
    print("Calling DeepSeek 4.1 Pro (model: deepseek-v4-pro)...")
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
    
    print(f"DeepSeek 4.1 Pro finished! finish_reason: {finish_reason}, In: {in_tokens}, Out: {out_tokens}, Content len: {len(content)}")
    if reasoning:
        print(f"Reasoning summary: {reasoning[:200]}...")
    
    log_api_usage("deepseek-v4-pro", in_tokens, out_tokens)
    return content

def extract_code_block(text, lang="dart"):
    pattern = rf"```{lang}\s*(.*?)\s*```"
    match = re.search(pattern, text, re.DOTALL)
    if match:
        return match.group(1).strip()
    pattern_generic = r"```\s*(.*?)\s*```"
    match = re.search(pattern_generic, text, re.DOTALL)
    if match:
        return match.group(1).strip()
    return text.strip()

def main():
    print("=== DeepSeek 4.1 Pro Multi-Device Responsive Pipeline ===")

    batches = [
        {
            "name": "Tablet Portrait & Landscape Layouts",
            "prompt": """You are DeepSeek 4.1 Pro (`deepseek-v4-pro`). Implement responsive tablet layouts for `_DaayakattaiBoardState` in `daayakattai_board.dart`:

1. `Widget _buildTabletPortraitLayout(BuildContext context, BoxConstraints constraints)`
   - Used for tablets in portrait orientation (600 <= width < 1024, height >= width, e.g. iPad portrait 768x1024).
   - Must avoid squishing the board with a wide vertical sidebar.
   - Layout Structure:
     - Top bar: `_buildTopHeaderRow(isCompact: true)` with gold border and background `#241007`.
     - If `_game.pendingRolls.isNotEmpty`: `_buildRollBankHorizontal()`.
     - Middle: `Expanded(child: Center(child: Padding(padding: const EdgeInsets.all(8.0), child: _buildBoardCanvas())))` - board gets ample square dimensions (up to 550-600px).
     - Bottom Deck: Height ~180-210px container styled in teak & brass (`#241007`, gold top border `#D4AF37` 0.4 alpha) containing a 2-column Row:
       - Left Column / Expanded: Centered `DiceAnimationWidget` (width 260, height 90) and a tactile roll button (height 44).
       - Right Column / Expanded: SingleChildScrollView with `_buildTurnAndRollBankBar()` and/or player standings.
     - Strict requirement: ZERO RenderFlex overflows, fluid touch targets.

2. `Widget _buildTabletLandscapeLayout(BuildContext context, BoxConstraints constraints)`
   - Used for tablets in landscape orientation (600 <= width < 1024, width > height, e.g. iPad landscape 1024x768).
   - Left: `Expanded(child: Center(child: Padding(padding: const EdgeInsets.all(10.0), child: _buildBoardCanvas())))`.
   - Right: Sidebar with fluid width: `final sidebarWidth = math.min(330.0, constraints.maxWidth * 0.36);`
     - Teak background `#241007`, left gold border `#E5B73B` 0.85 alpha.
     - SafeArea with `SingleChildScrollView`:
       - `_buildTopHeaderRow(isCompact: false)`
       - Divider
       - `_buildTurnAndRollBankBar()`
       - `_buildDiceSection(compact: false)`
       - `_buildScoreAndRankingsCard()`

3. Update the master `Widget build(BuildContext context)` dispatcher:
   - If `constraints.maxWidth < 600` -> `_buildCompactLayout(context, constraints)` (Phone)
   - Else if `constraints.maxWidth < 1024`:
     - If `constraints.maxHeight >= constraints.maxWidth` -> `_buildTabletPortraitLayout(context, constraints)` (Tablet Portrait)
     - Else -> `_buildTabletLandscapeLayout(context, constraints)` (Tablet Landscape)
   - Else -> `_buildWideLayout(context, constraints)` (Desktop)

Output ONLY valid Dart code enclosed in ```dart ... ```."""
        },
        {
            "name": "Game Setup Responsive Lobby",
            "prompt": """You are DeepSeek 4.1 Pro (`deepseek-v4-pro`). Implement responsive adaptations for `GameSetupScreen` in `lib/screens/game_setup_screen.dart`:

1. Responsive Container in `build(BuildContext context)`:
   - Use `LayoutBuilder` so the lobby adapts across Phone (< 600px), Tablet (600 - 1024px), and Desktop (> 1024px).
   - On Tablet and Desktop (`maxWidth >= 600`), center the scrollable content in a `Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 840), child: ...))` to prevent awkward wide stretching on 1080p/4K monitors.
   - On Phone (`maxWidth < 600`), use full width with 16px horizontal padding.

2. Responsive Player Profile Cards:
   - When `constraints.maxWidth >= 640`, render player profile configuration cards in a responsive 2-column Wrap or Grid (`width = (constraints.maxWidth - 48) / 2`), so on Tablet/Desktop, 4 players sit neatly in a 2x2 grid instead of a tall vertical column.
   - On Phone, render in standard single column.

Output the replacement `Widget build(BuildContext context)` and `Widget _buildPlayerList(bool isTabletOrDesktop, double maxWidth)` methods in ```dart ... ```."""
        }
    ]

    combined_code = []
    for batch in batches:
        print(f"\n--- Running DeepSeek 4.1 Pro Responsive Batch: {batch['name']} ---")
        out = call_deepseek_v4_pro(batch['prompt'])
        code = extract_code_block(out, "dart")
        combined_code.append(f"// ==================== DeepSeek 4.1 Pro: {batch['name']} ====================\n" + code)

    full_output = "\n\n".join(combined_code)
    output_file = os.path.join(ROOT_DIR, "scripts", "deepseek_v4_pro_generated_responsive.dart")
    with open(output_file, "w", encoding="utf-8") as f:
        f.write(full_output)
    print(f"\n[SUCCESS] Successfully saved all DeepSeek 4.1 Pro responsive widgets to: {output_file}")

if __name__ == "__main__":
    main()
