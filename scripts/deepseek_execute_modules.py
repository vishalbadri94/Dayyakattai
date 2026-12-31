import os
import sys
import json
import requests
import re

ROOT_DIR = r"c:\Users\visha\Desktop\Dayyakattai"
KEY_FILE = os.path.join(ROOT_DIR, "deepseek api")
ENGINE_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "daayakattai_engine.dart")
BOARD_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "daayakattai_board.dart")
AUDIO_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "services", "daayakattai_audio_service.dart")
HTML_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "web", "index.html")

with open(KEY_FILE, "r") as f:
    api_key = f.read().strip()

def call_deepseek(prompt: str, system: str = "You are an elite Flutter and game engineering expert.") -> str:
    headers = {
        "Authorization": f"Bearer {api_key}",
        "Content-Type": "application/json"
    }
    data = {
        "model": "deepseek-chat",
        "messages": [
            {"role": "system", "content": system},
            {"role": "user", "content": prompt}
        ],
        "temperature": 0.1
    }
    response = requests.post("https://api.deepseek.com/chat/completions", headers=headers, json=data)
    response.raise_for_status()
    content = response.json()["choices"][0]["message"]["content"]
    code_match = re.search(r"```(?:dart|javascript|html)?\s*([\s\S]*?)```", content)
    if code_match:
        return code_match.group(1).strip()
    return content.strip()

print("DeepSeek runner initialized.")

# ==============================================================================
# MODULE 1 & 2: ENGINE UPDATE (Forfeit State Tracking)
# ==============================================================================
print("\n--- Executing Module 1 & 2: Engine Forfeit State ---")
prompt_engine = """
In `daayakattai_engine.dart`, we need to track whether the last roll caused a 3-strike turn forfeiture so the UI can reliably announce it and display the warning.
Currently, when 3 consecutive bonus rolls occur:
```dart
      if (_consecutiveBonusCount == 3) {
        _pendingRolls.clear();
        _consecutiveBonusCount = 0;
        _rollingPhase = false;
        _advanceToNextPlayer();
        return roll;
      }
```
Because `_pendingRolls` was cleared, `currentRoll` becomes null in the UI callback, missing the forfeit alert!

Requirements:
1. In `DaayakattaiGame`, add:
   `bool _wasLastRollForfeited = false;`
   `bool get wasLastRollForfeited => _wasLastRollForfeited;`
2. In `rollDice()`:
   When `_consecutiveBonusCount == 3`:
     Set `_wasLastRollForfeited = true;`
   Otherwise:
     Set `_wasLastRollForfeited = false;`
3. In `_advanceToNextPlayer()`:
   Ensure `_wasLastRollForfeited` is not cleared prematurely before UI checks, or keep it until next `rollDice()`.

Provide the exact Dart snippet to patch `daayakattai_engine.dart`.
"""
engine_patch = call_deepseek(prompt_engine)
print("DeepSeek generated engine forfeit patch.")

# Apply engine patch
with open(ENGINE_FILE, "r", encoding="utf-8") as f:
    engine_code = f.read().replace("\r\n", "\n")

if "_wasLastRollForfeited" not in engine_code:
    engine_code = engine_code.replace(
        "  bool _extraRollGranted = false;\n  bool get extraRollGranted => _extraRollGranted;\n",
        "  bool _extraRollGranted = false;\n  bool get extraRollGranted => _extraRollGranted;\n\n  bool _wasLastRollForfeited = false;\n  bool get wasLastRollForfeited => _wasLastRollForfeited;\n",
        1
    )
    engine_code = engine_code.replace(
        "      if (_consecutiveBonusCount == 3) {\n        _pendingRolls.clear();",
        "      if (_consecutiveBonusCount == 3) {\n        _wasLastRollForfeited = true;\n        _pendingRolls.clear();",
        1
    )
    engine_code = engine_code.replace(
        "    _extraRollGranted = false;\n    final roll = _dice.roll();",
        "    _extraRollGranted = false;\n    _wasLastRollForfeited = false;\n    final roll = _dice.roll();",
        1
    )
    with open(ENGINE_FILE, "w", encoding="utf-8") as f:
        f.write(engine_code)
    print("daayakattai_engine.dart updated with wasLastRollForfeited.")

# ==============================================================================
# MODULE 1 (cont): AUDIO SERVICE & WEB SOUNDS
# ==============================================================================
print("\n--- Executing Module 1: Audio Service & Web Synthesizer ---")
with open(AUDIO_FILE, "r", encoding="utf-8") as f:
    audio_code = f.read().replace("\r\n", "\n")

# Update 5 to traditional வைகல்
if "5: 'ஐந்து'" in audio_code:
    audio_code = audio_code.replace("5: 'ஐந்து'", "5: 'வைகல்'")

# Add playMarbleTapSound if not present
if "playMarbleTapSound" not in audio_code:
    audio_code = audio_code.replace(
        "  Future<void> playDiceRollSound() async {",
        """  Future<void> playMarbleTapSound() async {
    try {
      playMetallicDiceRollSound(); // Uses web audio
    } catch (e) {
      debugPrint('Error playing marble tap sound: $e');
    }
  }

  Future<void> playDiceRollSound() async {""",
        1
    )

with open(AUDIO_FILE, "w", encoding="utf-8") as f:
    f.write(audio_code)
print("daayakattai_audio_service.dart updated with Vaigal and playMarbleTapSound.")

# Update web/index.html to add wood marble landing tap synthesizer
with open(HTML_FILE, "r", encoding="utf-8") as f:
    html_code = f.read().replace("\r\n", "\n")

if "playMarbleTapSound" not in html_code:
    wood_tap_js = """
    // Authentic Wooden Board Marble Landing Tap Synthesizer
    window.playMarbleTapSound = function() {
      try {
        const AudioContext = window.AudioContext || window.webkitAudioContext;
        if (!AudioContext) return;
        if (!window._diceAudioCtx) window._diceAudioCtx = new AudioContext();
        const ctx = window._diceAudioCtx;
        if (ctx.state === 'suspended') ctx.resume();
        const t = ctx.currentTime;
        
        // Crisp high-frequency glass-wood contact click
        const click = ctx.createOscillator();
        const clickGain = ctx.createGain();
        click.type = 'triangle';
        click.frequency.setValueAtTime(1850, t);
        click.frequency.exponentialRampToValueAtTime(320, t + 0.04);
        clickGain.gain.setValueAtTime(0.22, t);
        clickGain.gain.exponentialRampToValueAtTime(0.001, t + 0.04);
        click.connect(clickGain);
        clickGain.connect(ctx.destination);
        click.start(t);
        click.stop(t + 0.05);

        // Warm resonant wood body thud
        const body = ctx.createOscillator();
        const bodyGain = ctx.createGain();
        body.type = 'sine';
        body.frequency.setValueAtTime(180, t);
        body.frequency.exponentialRampToValueAtTime(65, t + 0.08);
        bodyGain.gain.setValueAtTime(0.35, t);
        bodyGain.gain.exponentialRampToValueAtTime(0.001, t + 0.08);
        body.connect(bodyGain);
        bodyGain.connect(ctx.destination);
        body.start(t);
        body.stop(t + 0.09);
      } catch (e) {
        console.warn('Marble tap sound error:', e);
      }
    };
"""
    html_code = html_code.replace(
        "    window.playMetallicDiceRollSound = function() {",
        wood_tap_js.strip() + "\n\n    window.playMetallicDiceRollSound = function() {",
        1
    )
    with open(HTML_FILE, "w", encoding="utf-8") as f:
        f.write(html_code)
    print("web/index.html updated with playMarbleTapSound Web Audio synthesizer.")

# ==============================================================================
# MODULE 3 & 4: BOARD UI, ACCESSIBILITY HITBOXES, ROLL BANK CHIPS & SOUND WIRING
# ==============================================================================
print("\n--- Requesting Module 3 & 4 Implementation from DeepSeek ---")
prompt_board = """
You are the world's master Flutter engineer and Senior Accessibility UX specialist.
We are upgrading `_DaayakattaiBoardState` in `daayakattai_board.dart`.

We need implementations for:
1. **Dice Sound & Forfeit Wiring**:
   - In `_rollDice()`: Call `_audio.playDiceRollSound();` immediately so the user hears the authentic metallic brass clatter as the dice start rolling!
   - In `DiceAnimationWidget.onAnimationComplete`:
     Check `_game.wasLastRollForfeited`.
     If forfeited:
       Call `_audio.speakForfeit();`
       Show SnackBar:
       ```dart
       ScaffoldMessenger.of(context).showSnackBar(
         const SnackBar(
           content: Text('3 முறை போனஸ்! உங்கள் முறை பறிபோனது! / 3 Consecutive Bonuses! Turn Forfeited.'),
           backgroundColor: Color(0xFF8B1E1E),
           duration: Duration(seconds: 3),
         ),
       );
       ```
     Else:
       Speak rolled value and call `_updateHighlights()`.

2. **Grandparent-Friendly Touch Hitboxes & Stack Disambiguation in `_handleTapUp(TapUpDetails details)`**:
   - Touch coordinates:
     `final Offset local = box.globalToLocal(details.globalPosition);`
   - For pieces in home state:
     Expand hit area so senior citizens don't have to hit a tiny 2x2 square:
     Check if tap is anywhere within the player's quadrant (`DaayakattaiBoardGeometry.isUnusedCorner(row, col)`) AND in the player's corner:
     Player 0 (North/Top-Left): `row <= 5 && col <= 5`
     Player 1 (East/Top-Right): `row <= 5 && col >= 9`
     Player 2 (South/Bottom-Right): `row >= 9 && col >= 9`
     Player 3 (West/Bottom-Left): `row >= 9 && col <= 5`
     OR within `cellW * 1.5` distance from `DaayakattaiBoardGeometry.homePieceOffset(rect, player.id, piece.id)`.
   - For pieces on outer or inner track:
     Calculate visual screen position for each piece:
     If stacked on the same cell with other pieces:
     Calculate `pieceCenter = cellCenter + Offset(stackOffset, stackOffset)` where `stackOffset = (i - (entries.length - 1) / 2.0) * cellW * 0.22`.
     Measure distance: `(local - pieceCenter).distance <= cellW * 0.55`.
     Select the closest matching legal piece to `local`!

3. **Roll Bank Chips Usability (Playable vs Disabled / Dimmed)**:
   - In `_buildTurnAndRollBankBar()`:
     Make chips 46px tall with 15sp bold text for elderly readability.
     For each roll `roll` in `_game.pendingRolls`:
     `final bool hasMoves = _game.getLegalMoves(specificRollValue: roll.value).isNotEmpty;`
     If `!hasMoves`:
       - Dim chip: `Opacity(opacity: 0.42)`
       - Background `Color(0xFF1F0808)`, border `Colors.white24`.
       - Text: `'${roll.value} (${rollNames[roll.value] ?? ''}) - வாய்ப்பில்லை'`
       - Non-tappable (onTap: null).
     If `hasMoves`:
       - If selected (`roll.value == _selectedRollValue`): gold background `Color(0xFFD9A843)`, black text, glowing gold shadow.
       - If unselected: rich wood background `Color(0xFF3F0E0E)`, gold border, gold text. Tapping selects that roll!

4. **Auto-Skip Visual Feedback & Marble Landing Tap**:
   - In `_updateHighlights()`:
     When auto-skipping an unplayable roll, show SnackBar:
     `'காய்களை நகர்த்த வாய்ப்பில்லை — அடுத்த வாய்ப்பு / No legal moves available — skipping roll'`
   - In `_handleMoveStatus(AnimationStatus status)`:
     When `status == AnimationStatus.completed`:
     Call `_audio.playMarbleTapSound();` to give a tactile wooden tap audio on landing!

5. **Compact Bottom Rolling Area**:
   - Keep the board area spacious. The `DiceAnimationWidget` is tap-to-roll. Include a clean, compact gold button or tap badge so it fits comfortably on any screen.

Output the complete, production-ready Dart code for `_buildTurnAndRollBankBar`, `_rollDice`, `_updateHighlights`, `_handleTapUp`, `_handleMoveStatus`, and the dice section in `build()`.
"""

print("Calling DeepSeek for Board enhancements...")
board_methods = call_deepseek(prompt_board)
with open(os.path.join(ROOT_DIR, "scripts", "deepseek_board_enhancements.dart"), "w", encoding="utf-8") as f:
    f.write(board_methods)
print(f"Saved scripts/deepseek_board_enhancements.dart ({len(board_methods)} bytes).")
