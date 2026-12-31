import os
import sys
import re
from openai import OpenAI

ROOT_DIR = r"c:\Users\visha\Desktop\Dayyakattai"
KEY_FILE = os.path.join(ROOT_DIR, "deepseek api")
TARGET_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "daayakattai_board.dart")

with open(KEY_FILE, "r") as f:
    api_key = f.read().strip()

with open(TARGET_FILE, "r", encoding="utf-8") as f:
    current_board_code = f.read()

# We extract the widget state part (lines 800 onwards) so DeepSeek has full context of the state methods,
# but we ask DeepSeek to produce the complete, flawless, end-to-end daayakattai_board.dart file.

client = OpenAI(api_key=api_key, base_url="https://api.deepseek.com")

prompt = f"""
You are the world's top Flutter & CustomPainter game engineer.
We are building a traditional South Indian Tamil "Daayakattai" (Dhayam) game.
The user provided a high-resolution reference photograph of the real wooden board.
The existing code has severe design and visual flaws:
1. In `DaayakattaiBoardGeometry.isUnusedCorner`, (row < 6 && col < 6) caused junction cells (5,5), (5,9), (9,5), (9,9) to be omitted!
2. In `_safeXColor`, ALL cells in the middle rows/cols had an 'X' drawn on them, and lines 349-357 tinted all cells in pastel colors. On the real board, ONLY tips, gates, and junctions have X and colors! All other cells are clean light maple wood with dark wood borders.
3. `_drawCornerPlatforms` drew bulky rounded wooden blocks with hole cutouts in the 4 corners instead of the clean polished wood board.
4. `_drawDiceSticks` drew two static fake dice sticks permanently in the center square on every frame!
5. `_drawWoodenEmblem` drew a circular fake gold medallion in the center.
6. Missing the authentic Tamil gold inlay script: "தாயம்" (top-left) and "விளையாட்டு" (top-right).
7. Missing corner floral brass filigree inlays in bottom-left and bottom-right corners.
8. Missing realistic brass corner brackets at the 4 outer corners.
9. Teams / Arm Colors in reference:
   - North (Top): Red
   - East (Right): Green
   - South (Bottom): Orange
   - West (Left): Purple

Here is the exact geometric and visual specification of the board:
- Grid size: 15 x 15 (indices 0..14).
- 4 Arms (each 3 cells wide and 6 cells long):
  - North Arm: rows 0..5, cols 6..8.
  - South Arm: rows 9..14, cols 6..8.
  - West Arm: rows 6..8, cols 0..5.
  - East Arm: rows 6..8, cols 9..14.
- Center Square:
  - 3x3 span (rows 6..8, cols 6..8).
  - Clean light maple wood square with two crisp diagonal intersecting dark lines connecting the 4 corners, dividing the center into 4 quadrant triangles. NO fake static dice sticks, NO circular emblem!
- 4 Inner Junction Corner Cells:
  - (5,5) Top-Left: Diagonal X dividing it into 4 triangles. Colors blend Purple & Red.
  - (5,9) Top-Right: Diagonal X dividing it into 4 triangles. Colors blend Green & Red.
  - (9,5) Bottom-Left: Diagonal X dividing it into 4 triangles. Colors blend Purple & Orange.
  - (9,9) Bottom-Right: Diagonal X dividing it into 4 triangles. Colors blend Green & Orange.
- Safe Cells (Malai / Kattai):
  - North Tip (0,7): Red background with dark diagonal X.
  - North Gate (5,7): Red background with dark diagonal X.
  - West Tip (7,0): Purple background with dark diagonal X.
  - West Gate (7,5): Purple background with dark diagonal X.
  - East Gate (7,9): Green background with dark diagonal X.
  - East Tip (7,14): Green background with dark diagonal X.
  - South Gate (9,7): Orange background with diagonal dividing slash.
  - South Tip (14,7): Orange background with dark diagonal X.
- Regular track cells: Clean light maple/ivory wood veneer `Color(0xFFF3E5C8)` with dark burnished wood borders `Color(0xFF2A1508)`. NO extraneous X marks.
- Outer Board & Finish:
  - Rich warm walnut/teak wood texture with horizontal wood grain lines.
  - Outer brass corner brackets with rivet accents.
  - Gold double-line inlay border.
  - Tamil script painted using `TextPainter`: "தாயம்" in top-left home area, "விளையாட்டு" in top-right home area (gold color `Color(0xFFD9A843)`, bold font).
  - Bottom-left and bottom-right corner floral filigree emblems.
- Marble Pieces:
  - 4 glass marbles per player resting in the 4 corners when in home base.
  - Rendered with radial gradient, broad soft highlight, specular white pinpoint, drop shadow, and selection pulse glow.
- Performance & Guidelines:
  - Wrap CustomPaint in RepaintBoundary.
  - Implement `shouldRepaint` accurately.
  - All existing widget functionality (dice rolling, audio, turn management, scenario tester, reset, tap handling) must be fully preserved and working.

Please generate the COMPLETE, fully compilable Dart code for `daayakattai_board.dart`.
Output ONLY the raw Dart code enclosed in ```dart ... ```.
"""

print("Calling DeepSeek-Reasoner (DeepSeek strongest model) to generate daayakattai_board.dart...")
try:
    response = client.chat.completions.create(
        model="deepseek-reasoner",
        messages=[
            {"role": "system", "content": "You are an elite Flutter graphics and game developer. Output complete, production-ready Dart code with no placeholders or omissions."},
            {"role": "user", "content": prompt}
        ],
        max_tokens=8192
    )

    reasoning = getattr(response.choices[0].message, "reasoning_content", None)
    if reasoning:
        print("\n--- DeepSeek Reasoning Summary (First 500 chars) ---")
        print(reasoning[:500] + "...\n")

    code = response.choices[0].message.content
    print(f"DeepSeek returned {len(code)} characters.")

    # Extract code from ```dart ... ```
    match = re.search(r"```dart\s*(.*?)\s*```", code, re.DOTALL)
    if match:
        clean_code = match.group(1)
    else:
        clean_code = code

    output_path = TARGET_FILE
    with open(output_path, "w", encoding="utf-8") as f:
        f.write(clean_code)

    print(f"Successfully wrote generated code to {output_path} ({len(clean_code)} bytes).")

except Exception as e:
    print(f"DeepSeek call failed: {e}")
    sys.exit(1)
