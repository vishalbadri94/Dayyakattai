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
    original_code = f.read()

# We want DeepSeek to generate DaayakattaiBoardGeometry and DaayakattaiBoardPainter
prompt = """
You are an expert Flutter graphics engineer. Rewrite the `DaayakattaiBoardGeometry` and `DaayakattaiBoardPainter` classes in Dart for the traditional Tamil Daayakattai (Dhayam) board game to match a physical wooden board photo with 100% precision.

CRITICAL BOARD GEOMETRY & VISUAL RULES (15x15 GRID):
1. Grid size is 15x15 (rows 0..14, cols 0..14).
2. Four arms (cruciform):
   - North Arm: rows 0..5, cols 6..8 (3 columns, 6 rows)
   - South Arm: rows 9..14, cols 6..8 (3 columns, 6 rows)
   - West Arm: rows 6..8, cols 0..5 (6 columns, 3 rows)
   - East Arm: rows 6..8, cols 9..14 (6 columns, 3 rows)
3. Center HOME Square:
   - Exactly spans 3x3 cells (rows 6..8, cols 6..8).
   - Drawn as a seamless square of light maple wood veneer with two crisp dark diagonal lines connecting corner-to-corner (forming 4 quadrant triangles).
   - DO NOT draw static fake dice sticks in the center! DO NOT draw a circular medallion!
4. Four Inner Junction Corner Cells (The inner elbows between arms):
   - (5, 5) Top-Left: Diagonal 'X' dividing into 4 triangles. Colors blend Purple and Red (adjoining arms).
   - (5, 9) Top-Right: Diagonal 'X' dividing into 4 triangles. Colors blend Green and Red.
   - (9, 5) Bottom-Left: Diagonal 'X' dividing into 4 triangles. Colors blend Purple and Orange.
   - (9, 9) Bottom-Right: Diagonal 'X' dividing into 4 triangles. Colors blend Green and Orange.
   - NOTE: In DaayakattaiBoardGeometry, `isUnusedCorner(row, col)` MUST NOT mark (5,5), (5,9), (9,5), (9,9) as unused!
     Unused corners are:
     - Top-Left: row <= 5 && col <= 5 EXCEPT (5,5)
     - Top-Right: row <= 5 && col >= 9 EXCEPT (5,9)
     - Bottom-Left: row >= 9 && col <= 5 EXCEPT (9,5)
     - Bottom-Right: row >= 9 && col >= 9 EXCEPT (9,9)
5. Safe Cells (Malai / Kattai):
   - North Tip (0, 7): Red background with black diagonal X.
   - North Gate (5, 7): Red background with black diagonal X.
   - West Tip (7, 0): Purple background with black diagonal X.
   - West Gate (7, 5): Purple background with black diagonal X.
   - East Gate (7, 9): Green background with black diagonal X.
   - East Tip (7, 14): Green background with black diagonal X.
   - South Gate (9, 7): Orange background with diagonal dividing slash.
   - South Tip (14, 7): Orange background with black diagonal X.
   - Plus the 4 junctions (5,5), (5,9), (9,5), (9,9).
6. Regular Track Cells:
   - Clean light maple/ivory wood veneer (Color(0xFFF4E8D1)) with dark wenge borders (Color(0xFF23120B)).
   - Absolutely NO pastel color tints on inner tracks! NO X on cells other than safe cells!
7. Outer Board Wooden Frame & Accents:
   - Polished walnut/teak wood background with subtle horizontal grain lines and soft vignette.
   - Outer solid brass corner brackets with rivet accents.
   - Fine double-line gold inlay border (Color(0xFFD9A843)).
   - Inlaid Tamil script via TextPainter:
     - "தாயம்" in the top-left corner area.
     - "விளையாட்டு" in the top-right corner area.
     (Color: Color(0xFFD9A843), bold, sized appropriately relative to cell size).
   - Traditional floral brass filigree inlays in the bottom-left and bottom-right corners.
8. 3D Glass Marbles (Pawns / Coins):
   - 4 marbles per player in their corner home bases when not on the track.
   - Realistic 3D glass rendering: drop shadow, radial gradient (dark edge to luminous center), broad soft ambient highlight, crisp specular pinpoint highlight, and animated green pulse glow when selected.
   - Marble colors matching reference photo:
     - Player 0: Ruby Red / Wine
     - Player 1: Cobalt Blue
     - Player 2: Emerald Green
     - Player 3: Fiery Amber / Orange
9. Follow `flutter-custom-painter` best practices:
   - Clean `shouldRepaint` method comparing key state fields.
   - Efficient rendering without allocating paths inside tight loops.

Please generate ONLY the two classes:
`class DaayakattaiBoardGeometry`
and
`class DaayakattaiBoardPainter extends CustomPainter`

Enclose your output in ```dart ... ```.
"""

client = OpenAI(api_key=api_key, base_url="https://api.deepseek.com")

print("Calling DeepSeek (deepseek-chat - DeepSeek V3 strongest coding model)...")
try:
    response = client.chat.completions.create(
        model="deepseek-chat",
        messages=[
            {"role": "system", "content": "You are an elite Flutter graphics and game developer specializing in custom painters and game geometry."},
            {"role": "user", "content": prompt}
        ],
        temperature=0.2,
        max_tokens=6000
    )

    code = response.choices[0].message.content
    print(f"DeepSeek returned {len(code)} characters.")

    match = re.search(r"```dart\s*(.*?)\s*```", code, re.DOTALL)
    generated_classes = match.group(1) if match else code

    # Save to scratch for verification
    scratch_out = os.path.join(ROOT_DIR, "scripts", "deepseek_generated_board.dart")
    with open(scratch_out, "w", encoding="utf-8") as f:
        f.write(generated_classes)

    print(f"Saved generated classes to {scratch_out}")

except Exception as e:
    print(f"DeepSeek call failed: {e}")
    sys.exit(1)
