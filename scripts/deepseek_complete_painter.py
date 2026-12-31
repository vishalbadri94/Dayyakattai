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
Write the complete, self-contained, production-ready Dart class `DaayakattaiBoardPainter extends CustomPainter`.
It must compile with ZERO errors in Flutter.

Here are the requirements and signatures:
1. Imports and constants already exist above this class:
   `const int _gridSize = 15;`
   Colors:
   `const Color _woodBg = Color(0xFF3E2212);`
   `const Color _woodGrain = Color(0xFF241006);`
   `const Color _cellMaple = Color(0xFFF5EACD);`
   `const Color _cellBorder = Color(0xFF2A1508);`
   `const Color _goldInlay = Color(0xFFD9A843);`
   `const Color _brass = Color(0xFFD4AF37);`
   `const Color _safeRed = Color(0xFFD62E2E);`
   `const Color _safePurple = Color(0xFF7B2CBF);`
   `const Color _safeGreen = Color(0xFF2E9E4F);`
   `const Color _safeOrange = Color(0xFFE85D04);`

2. Geometry class `DaayakattaiBoardGeometry` already exists and has:
   - `DaayakattaiBoardGeometry.boardRect(Size size)` -> Rect
   - `DaayakattaiBoardGeometry.cellCenter(Rect boardRect, int row, int col)` -> Offset
   - `DaayakattaiBoardGeometry.homePieceOffset(Rect boardRect, int playerId, int pieceId)` -> Offset
   - `DaayakattaiBoardGeometry.isUnusedCorner(int row, int col)` -> bool
   - `DaayakattaiBoardGeometry.isSafeCrossCell(int row, int col)` -> bool

3. `DaayakattaiBoardPainter` fields & constructor:
```dart
class DaayakattaiBoardPainter extends CustomPainter {
  final DaayakattaiGame game;
  final Set<String> validPieceKeys;
  final double pulse;
  final String? movingPieceKey;
  final BoardCoordinate? moveFromCell;
  final BoardCoordinate? moveToCell;
  final double moveProgress;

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

4. Methods to implement inside `DaayakattaiBoardPainter`:
   - `@override void paint(Canvas canvas, Size size)`:
     - `final Rect boardRect = DaayakattaiBoardGeometry.boardRect(size);`
     - `final double cellW = boardRect.width / _gridSize;`
     - `final double cellH = boardRect.height / _gridSize;`
     - Calls:
       `_drawWoodBackground(canvas, size, boardRect, cellW);`
       `_drawGoldInlayBorders(canvas, boardRect, cellW);`
       `_drawTamilScriptInlays(canvas, boardRect, cellW);`
       `_drawCornerFiligree(canvas, boardRect, cellW);`
       `_drawBrassCornerBrackets(canvas, boardRect, cellW);`
       `_drawGridCells(canvas, boardRect, cellW, cellH);`
       `_drawCenterHomeSquare(canvas, boardRect, cellW, cellH);`
       `_drawPieces(canvas, boardRect, cellW, cellH);`

   - `_drawWoodBackground(Canvas canvas, Size size, Rect boardRect, double cellW)`:
     - Fills `Offset.zero & size` with rich teak/walnut gradient.
     - Adds subtle horizontal wood grain lines.
     - Adds radial vignette.

   - `_drawGoldInlayBorders(Canvas canvas, Rect boardRect, double cellW)`:
     - Double gold line fillet inlay around boardRect.

   - `_drawTamilScriptInlays(Canvas canvas, Rect boardRect, double cellW)`:
     - Paints gold Tamil text using TextPainter:
       - "தாயம்" in top-left corner (at `boardRect.left + cellW * 1.5, boardRect.top + cellW * 0.8`).
       - "விளையாட்டு" in top-right corner (at `boardRect.right - cellW * 5.0, boardRect.top + cellW * 0.8`).
       - TextStyle: `color: _goldInlay, fontSize: cellW * 0.85, fontWeight: FontWeight.bold`.

   - `_drawCornerFiligree(Canvas canvas, Rect boardRect, double cellW)`:
     - Subtle floral brass filigree in bottom-left and bottom-right corners.

   - `_drawBrassCornerBrackets(Canvas canvas, Rect boardRect, double cellW)`:
     - Brass L-shaped corner plates at the 4 outer corners with rivet circles.

   - `_drawGridCells(Canvas canvas, Rect boardRect, double cellW, double cellH)`:
     - Loops `row = 0..14`, `col = 0..14`.
     - Skip if `DaayakattaiBoardGeometry.isUnusedCorner(row, col)`.
     - Skip if `row >= 6 && row <= 8 && col >= 6 && col <= 8` (center home square).
     - Cell rect: `Rect.fromLTWH(boardRect.left + col * cellW, boardRect.top + row * cellH, cellW, cellH).deflate(0.6)`.
     - If safe cell / junction:
       - (0,7) & (5,7): Red background with black diagonal X.
       - (7,0) & (7,5): Purple background with black diagonal X.
       - (7,9) & (7,14): Green background with black diagonal X.
       - (14,7): Orange background with black diagonal X.
       - (9,7): Orange background with diagonal dividing slash.
       - (5,5): Dual-color junction (Purple & Red) with diagonal X.
       - (5,9): Dual-color junction (Green & Red) with diagonal X.
       - (9,5): Dual-color junction (Purple & Orange) with diagonal X.
       - (9,9): Dual-color junction (Green & Orange) with diagonal X.
     - Else:
       - Light maple veneer fill `_cellMaple` with dark border `_cellBorder`.

   - `_drawCenterHomeSquare(Canvas canvas, Rect boardRect, double cellW, double cellH)`:
     - Rect: rows 6..8, cols 6..8: `Rect.fromLTWH(boardRect.left + 6 * cellW, boardRect.top + 6 * cellH, cellW * 3, cellH * 3).deflate(0.6)`.
     - Fills with `_cellMaple`.
     - Draws diagonal dark lines from topLeft to bottomRight, and topRight to bottomLeft.
     - Draws outer border `_cellBorder`.
     - (NO fake static dice sticks, NO circular emblem).

   - `_drawPieces(Canvas canvas, Rect boardRect, double cellW, double cellH)`:
     - Groups pieces by cell center (handling stacking offsets for pieces on same cell).
     - For each piece:
       - If `piece.state == PieceState.home`:
         `center = DaayakattaiBoardGeometry.homePieceOffset(boardRect, player.id, piece.id);`
       - Else:
         `center = DaayakattaiBoardGeometry.cellCenter(boardRect, piece.coordinate!.x, piece.coordinate!.y);`
       - If moving piece, interpolates with `moveProgress`.
       - Calls `_drawMarble(canvas, center, radius, _teamColor(player.teamId), isSelected)`.

   - `_drawMarble(Canvas canvas, Offset center, double r, Color marbleColor, bool selected)`:
     - If selected: green pulse glow outline.
     - Drop shadow.
     - 3D glass marble with RadialGradient.
     - Broad soft highlight.
     - Specular white pinpoint highlight.

   - `Color _teamColor(int teamId)`:
     - 0: `_safeRed`, 1: `Color(0xFF2E6FD6)` (Cobalt Blue), 2: `_safeGreen`, 3: `_safeOrange`.

   - `@override bool shouldRepaint(covariant DaayakattaiBoardPainter oldDelegate)`:
     - Checks `pulse`, `moveProgress`, `movingPieceKey`, `validPieceKeys.length`.

Output ONLY the complete class `class DaayakattaiBoardPainter extends CustomPainter { ... }` enclosed in ```dart ... ```.
Make sure all methods are fully closed and all variables defined!
"""

client = OpenAI(api_key=api_key, base_url="https://api.deepseek.com")

print("Calling DeepSeek (deepseek-chat) to generate complete DaayakattaiBoardPainter...")
response = client.chat.completions.create(
    model="deepseek-chat",
    messages=[
        {"role": "system", "content": "You are an expert Flutter game and graphics developer. Output complete, flawless Dart code."},
        {"role": "user", "content": prompt}
    ],
    temperature=0.1,
    max_tokens=5500
)

code = response.choices[0].message.content
match = re.search(r"```dart\s*(.*?)\s*```", code, re.DOTALL)
painter_code = match.group(1) if match else code

out_file = os.path.join(ROOT_DIR, "scripts", "deepseek_painter_clean.dart")
with open(out_file, "w", encoding="utf-8") as f:
    f.write(painter_code)

print(f"Successfully generated painter ({len(painter_code)} bytes).")
