import os
import sys
import re
from openai import OpenAI

ROOT_DIR = r"c:\Users\visha\Desktop\Dayyakattai"
KEY_FILE = os.path.join(ROOT_DIR, "deepseek api")
TARGET_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "daayakattai_board.dart")

with open(KEY_FILE, "r") as f:
    api_key = f.read().strip()

prompt = """
You are the world's master Flutter CustomPainter artist.
The user wants the game screen to look at the absolute highest visual quality, indistinguishable from a luxury handcrafted South Indian wooden Daayakattai board.

Please generate the complete, production-grade, zero-error Dart class `DaayakattaiBoardPainter extends CustomPainter`.

VISUAL DETAILS TO REPLICATE FROM THE REFERENCE PHOTOGRAPH:
1. Physical Wood Slab:
   - Deep warm Indian rosewood / walnut base (`Color(0xFF532A12)` to `Color(0xFF321607)`).
   - Organic wood grain with fine horizontal & wavy wood fiber striations.
   - 3D board bevel: subtle highlight on top-left edge, deep shadow on bottom-right edge so the board looks like a physical 1-inch thick wooden board resting on a table.
   - Vignette effect darkening towards the edges.

2. Brass Corner Brackets:
   - 4 outer corners feature solid cast brass corner protectors with curved scalloped inner cutouts.
   - Drawn with brass metallic gradient (`Color(0xFFF3D572)`, `Color(0xFFC99A2C)`, `Color(0xFF8B6508)`), dark border, and circular brass rivet pins with specular highlights.

3. Gold Fillet Inlay:
   - Double-line fine gold inlay routed into the wood around the perimeter.

4. Authentic Tamil Gold Inlay Typography:
   - Top-left quadrant: "தாயம்"
   - Top-right quadrant: "விளையாட்டு"
   - Using TextPainter, font 'Noto Sans Tamil', bold, gold metallic gradient or `Color(0xFFD9A843)`, with subtle deboss drop-shadow.

5. Floral Corner Filigree:
   - Bottom-left and bottom-right quadrants feature the traditional 3-leaf floral brass inlay carving seen in the reference photo.

6. 15x15 Cruciform Grid:
   - Track cells made of light maple wood veneer (`Color(0xFFF5EACD)` to `Color(0xFFECD8B4)`).
   - Dark ebony grid line dividers (`Color(0xFF200F07)`).
   - Safe Cells (Malai / Kattai):
     - North Tip (0,7) & Gate (5,7): Rich Ruby Red (`Color(0xFFB71C1C)`) with black diagonal cross bars.
     - West Tip (7,0) & Gate (7,5): Royal Amethyst Purple (`Color(0xFF5E1788)`) with black diagonal cross bars.
     - East Tip (7,14) & Gate (7,9): Emerald Green (`Color(0xFF1B5E20)`) with black diagonal cross bars.
     - South Tip (14,7): Amber Orange (`Color(0xFFE65100)`) with black diagonal cross bars.
     - South Gate (9,7): Amber Orange with single diagonal dividing slash from top-left to bottom-right.
     - 4 Junctions (5,5), (5,9), (9,5), (9,9):
       - Divided into 4 triangles by an X:
         - (5,5): Purple top/bottom, Red left/right.
         - (5,9): Green top/bottom, Red left/right.
         - (9,5): Purple top/bottom, Orange left/right.
         - (9,9): Green top/bottom, Orange left/right.
     - Regular track cells: Pure clean light wood veneer with dark ebony borders. NO bogus tints or extra X marks!

7. Center HOME Square:
   - 3x3 span (rows 6..8, cols 6..8).
   - Continuous seamless maple veneer wood with two crisp diagonal crossing lines dividing it into 4 quadrants.
   - Clean, elegant wood (NO fake static sticks, NO circular emblem).

8. Realistic 3D Glass Marbles (Pawns):
   - Multi-pass photorealistic glass rendering:
     - Soft directional drop shadow under each marble.
     - Deep glass body with 3-stop radial gradient (translucent core to dark refracted rim).
     - Internal glass swirl / color depth.
     - Broad ambient light curve reflection.
     - Crisp bright white pinpoint specular highlight.
     - Pulsing selection aura glow when a piece can be moved.
   - 4 glass marble colors matching the photo:
     - Player 0: Deep Forest / Emerald Green
     - Player 1: Cobalt / Sapphire Blue
     - Player 2: Fiery Amber / Orange
     - Player 3: Obsidian / Black or Ruby Red
   - Home base: 4 marbles per player neatly resting in a 2x2 arrangement in their corner quadrant.
   - Stacking support when multiple pieces occupy the same track cell.

9. Technical requirements:
   - Constructor:
     ```dart
     DaayakattaiBoardPainter({
       required this.game,
       required this.validPieceKeys,
       required this.pulse,
       this.movingPieceKey,
       this.moveFromCell,
       this.moveToCell,
       this.moveProgress = 0.0,
     });
     ```
   - All fields properly declared (`DaayakattaiGame game`, etc.).
   - Uses `Piece` class from `daayakattai_engine.dart` (`player.pieces`, `piece.id`, `piece.owner.teamId`, `piece.state == PieceState.home`, `piece.coordinate`).
   - `shouldRepaint` properly implemented.
   - Compiles with ZERO errors and optimal performance.

Output ONLY the complete class `class DaayakattaiBoardPainter extends CustomPainter { ... }` enclosed in ```dart ... ```.
Make sure every bracket is closed and all methods are completely written!
"""

client = OpenAI(api_key=api_key, base_url="https://api.deepseek.com")

print("Calling DeepSeek (deepseek-chat) for Masterpiece Painter...")
response = client.chat.completions.create(
    model="deepseek-chat",
    messages=[
        {"role": "system", "content": "You are the world's foremost Flutter custom painter expert. Generate complete, exquisite, fully compilable Dart code."},
        {"role": "user", "content": prompt}
    ],
    temperature=0.1,
    max_tokens=6500
)

code = response.choices[0].message.content
match = re.search(r"```dart\s*(.*?)\s*```", code, re.DOTALL)
painter_code = match.group(1) if match else code

out_file = os.path.join(ROOT_DIR, "scripts", "deepseek_masterpiece_painter.dart")
with open(out_file, "w", encoding="utf-8") as f:
    f.write(painter_code)

print(f"Masterpiece painter saved to {out_file} ({len(painter_code)} bytes).")
