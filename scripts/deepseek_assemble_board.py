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
    full_content = f.read()

# Split the file at "class DaayakattaiBoard extends StatefulWidget"
split_marker = "class DaayakattaiBoard extends StatefulWidget"
if split_marker not in full_content:
    print("Error: split marker not found.")
    sys.exit(1)

parts = full_content.split(split_marker)
board_widget_and_state = split_marker + parts[1]

# Prompt DeepSeek to write the first part (imports, constants, DaayakattaiBoardGeometry, DaayakattaiBoardPainter)
prompt = """
You are an expert Flutter game and graphics engineer.
Generate the top half of `daayakattai_board.dart` containing:
1. All required imports (`dart:math as math`, `package:flutter/material.dart`, `daayakattai_engine.dart`, etc.)
2. Constants and Enums (`_gridSize = 15`, `DaayakattaiTeam`, color definitions)
3. `class DaayakattaiBoardGeometry`
4. `class DaayakattaiBoardPainter extends CustomPainter`

CRITICAL REQUIREMENTS:
A. DaayakattaiBoardGeometry:
   - `_gridSize = 15`
   - `isUnusedCorner(int row, int col)`:
     Unused corners are:
     - Top-left: row <= 5 && col <= 5 EXCEPT (5,5)
     - Top-right: row <= 5 && col >= 9 EXCEPT (5,9)
     - Bottom-left: row >= 9 && col <= 5 EXCEPT (9,5)
     - Bottom-right: row >= 9 && col >= 9 EXCEPT (9,9)
     (Crucial: (5,5), (5,9), (9,5), (9,9) are NOT unused corners, they are playable junction cells!)
   - `isSafeCrossCell(int row, int col)`:
     Returns true for:
     Tips: (0,7), (7,0), (7,14), (14,7)
     Gates: (5,7), (7,5), (7,9), (9,7)
     Junctions: (5,5), (5,9), (9,5), (9,9)
   - `boardRect(Size size)`:
     Returns centered square Rect with minimal padding.
   - `cellCenter(Rect boardRect, int row, int col)`:
     `Offset(boardRect.left + (col + 0.5) * boardRect.width / _gridSize, boardRect.top + (row + 0.5) * boardRect.height / _gridSize)`
   - `homePieceOffset(Rect boardRect, int playerId, int pieceId)`:
     Returns Offset in the 4 outer wooden corner areas:
     - Player 0: Top-Left corner (center around col 2.5, row 2.5) with 2x2 marble grid
     - Player 1: Top-Right corner (center around col 11.5, row 2.5) with 2x2 marble grid
     - Player 2: Bottom-Right corner (center around col 11.5, row 11.5) with 2x2 marble grid
     - Player 3: Bottom-Left corner (center around col 2.5, row 11.5) with 2x2 marble grid

B. DaayakattaiBoardPainter:
   - Constructor signature:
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
   - Fields:
     `final DaayakattaiGame game;`
     `final Set<String> validPieceKeys;`
     `final double pulse;`
     `final String? movingPieceKey;`
     `final BoardCoordinate? moveFromCell;`
     `final BoardCoordinate? moveToCell;`
     `final double moveProgress;`

   - `paint(Canvas canvas, Size size)`:
     1. `final Rect boardRect = DaayakattaiBoardGeometry.boardRect(size);`
     2. `final double cellW = boardRect.width / _gridSize;`
     3. `final double cellH = boardRect.height / _gridSize;`
     4. `_drawWoodBackground(canvas, size, boardRect);`
     5. `_drawGoldInlayBorders(canvas, boardRect, cellW);`
     6. `_drawTamilScriptInlays(canvas, boardRect, cellW);` // "தாயம்" in top-left, "விளையாட்டு" in top-right using TextPainter in gold Color(0xFFD9A843)
     7. `_drawCornerFiligree(canvas, boardRect, cellW);` // floral filigree in bottom-left and bottom-right corners
     8. `_drawBrassCornerBrackets(canvas, boardRect, cellW);` // 4 outer corners with brass plates & rivet pins
     9. `_drawGridCells(canvas, boardRect, cellW, cellH);`
        - Playable track cells: Color(0xFFF5EACD) light maple veneer with rich dark wenge border Color(0xFF241006). NO pastel tints!
        - Safe cells (with black diagonal X):
          - North Tip (0,7) & Gate (5,7): Rich Red Color(0xFFD62E2E)
          - West Tip (7,0) & Gate (7,5): Rich Purple Color(0xFF7B2CBF)
          - East Tip (7,14) & Gate (7,9): Rich Emerald Green Color(0xFF2E9E4F)
          - South Tip (14,7): Rich Orange Color(0xFFE85D04)
          - South Gate (9,7): Rich Orange Color(0xFFE85D04) with diagonal dividing slash
        - Junction cells (5,5), (5,9), (9,5), (9,9):
          Drawn with diagonal X dividing into 4 triangles blending the two adjoining arm colors!
          - (5,5): Red & Purple
          - (5,9): Red & Green
          - (9,5): Purple & Orange
          - (9,9): Green & Orange
     10. `_drawCenterHomeSquare(canvas, boardRect, cellW, cellH);`
         - Spans rows 6..8, cols 6..8 (3x3 cells).
         - Clean light maple wood square with two crisp diagonal intersecting dark lines connecting corner-to-corner (forming 4 triangles). NO static fake dice sticks! NO circular medallion!
     11. `_drawPieces(canvas, boardRect, cellW, cellH);`
         - Draw 3D glass marbles with radial gradient, broad soft highlight, specular white highlight pinpoint, drop shadow, and selection pulse glow.
         - Team colors:
           - Player 0: Ruby Red
           - Player 1: Cobalt Blue
           - Player 2: Emerald Green
           - Player 3: Fiery Amber/Orange

   - `shouldRepaint(covariant DaayakattaiBoardPainter oldDelegate)`:
     Check pulse, moveProgress, movingPieceKey, validPieceKeys.length.

Generate ONLY the Dart code for this top half (from imports down to the end of `DaayakattaiBoardPainter`).
Do NOT output markdown explanations, just raw Dart enclosed in ```dart ... ```.
"""

client = OpenAI(api_key=api_key, base_url="https://api.deepseek.com")

print("Calling DeepSeek (deepseek-chat) to generate complete painter & geometry...")
response = client.chat.completions.create(
    model="deepseek-chat",
    messages=[
        {"role": "system", "content": "You are an expert Flutter game rendering developer."},
        {"role": "user", "content": prompt}
    ],
    temperature=0.1,
    max_tokens=5000
)

code = response.choices[0].message.content
match = re.search(r"```dart\s*(.*?)\s*```", code, re.DOTALL)
top_half = match.group(1) if match else code

# Combine top half with bottom half (widget & state)
full_new_file = top_half.strip() + "\n\n" + board_widget_and_state.strip() + "\n"

with open(TARGET_FILE, "w", encoding="utf-8") as f:
    f.write(full_new_file)

print(f"Successfully assembled {TARGET_FILE} ({len(full_new_file)} bytes).")
