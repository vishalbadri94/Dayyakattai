import os
import sys

ROOT_DIR = r"c:\Users\visha\Desktop\Dayyakattai"
BOARD_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "daayakattai_board.dart")

masterpiece_painter = """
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

  @override
  void paint(Canvas canvas, Size size) {
    final Rect boardRect = DaayakattaiBoardGeometry.boardRect(size);
    if (boardRect.width <= 0 || boardRect.height <= 0) return;

    final double cellW = boardRect.width / _gridSize;
    final double cellH = boardRect.height / _gridSize;

    // 1. PHYSICAL 3D WOOD SLAB & NATURAL GRAIN
    _drawWoodSlab(canvas, size, boardRect, cellW);

    // 2. DOUBLE GOLD FILLET INLAY
    _drawGoldInlay(canvas, boardRect, cellW);

    // 3. AUTHENTIC GOLD INLAID TAMIL SCRIPT
    _drawTamilTypography(canvas, boardRect, cellW);

    // 4. TRADITIONAL FLORAL BRASS FILIGREE (BOTTOM CORNERS)
    _drawFloralFiligree(canvas, boardRect, cellW);

    // 5. CAST BRASS CORNER BRACKETS WITH RIVETS
    _drawBrassCorners(canvas, boardRect, cellW);

    // 6. 15x15 CRUCIFORM TRACK CELLS & SAFE CELLS
    _drawGrid(canvas, boardRect, cellW, cellH);

    // 7. CENTER 3x3 HOME ARENA
    _drawCenterHome(canvas, boardRect, cellW, cellH);

    // 8. 3D GLASS MARBLES (PAWNS) WITH REFRACTIONS & HIGHLIGHTS
    _drawPieces(canvas, boardRect, cellW, cellH);
  }

  // ==========================================================================
  // 1. PHYSICAL WOOD SLAB WITH 3D BEVEL & ORGANIC GRAIN
  // ==========================================================================
  void _drawWoodSlab(Canvas canvas, Size size, Rect boardRect, double cellW) {
    // Rich multi-tone Indian walnut / rosewood gradient
    final Rect slabRect = boardRect;
    final RRect slabRRect = RRect.fromRectAndRadius(slabRect, const Radius.circular(10));

    // Outer drop shadow onto the table
    final Paint shadowPaint = Paint()
      ..color = const Color(0x88000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawRRect(slabRRect.shift(const Offset(4, 6)), shadowPaint);

    final Paint woodPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF6E3B1E),
          Color(0xFF552D16),
          Color(0xFF3F200E),
          Color(0xFF2C1408),
        ],
        stops: [0.0, 0.35, 0.7, 1.0],
      ).createShader(slabRect);
    canvas.drawRRect(slabRRect, woodPaint);

    // Organic wavy wood grain lines
    final Paint grainPaint = Paint()
      ..color = const Color(0x18000000)
      ..strokeWidth = 1.0;

    final math.Random random = math.Random(108);
    for (int i = 0; i < 75; i++) {
      final double y = slabRect.top + random.nextDouble() * slabRect.height;
      final Path path = Path()..moveTo(slabRect.left, y);
      const int steps = 30;
      final double stepW = slabRect.width / steps;
      for (int s = 1; s <= steps; s++) {
        final double x = slabRect.left + s * stepW;
        final double wave = math.sin(s * 0.45 + i * 1.7) * 2.2;
        path.lineTo(x, y + wave);
      }
      canvas.drawPath(path, grainPaint);
    }

    // Top-left 3D bevel highlight
    final Paint highlightPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = const Color(0x40FFFFFF);
    canvas.drawLine(slabRect.topLeft + const Offset(1, 1), slabRect.topRight + const Offset(-1, 1), highlightPaint);
    canvas.drawLine(slabRect.topLeft + const Offset(1, 1), slabRect.bottomLeft + const Offset(1, -1), highlightPaint);

    // Bottom-right 3D bevel shadow
    final Paint edgeShadowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = const Color(0x60000000);
    canvas.drawLine(slabRect.bottomLeft + const Offset(1, -1), slabRect.bottomRight + const Offset(-1, -1), edgeShadowPaint);
    canvas.drawLine(slabRect.topRight + const Offset(-1, 1), slabRect.bottomRight + const Offset(-1, -1), edgeShadowPaint);

    // Soft radial vignette
    final Paint vignettePaint = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 0.85,
        colors: [
          Colors.transparent,
          const Color(0x22000000),
          const Color(0x55000000),
        ],
        stops: const [0.55, 0.8, 1.0],
      ).createShader(slabRect);
    canvas.drawRRect(slabRRect, vignettePaint);
  }

  // ==========================================================================
  // 2. DOUBLE GOLD FILLET INLAY
  // ==========================================================================
  void _drawGoldInlay(Canvas canvas, Rect boardRect, double cellW) {
    final Paint outerGold = Paint()
      ..color = const Color(0xFFD9A843)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.8, cellW * 0.07);

    final Paint innerGold = Paint()
      ..color = const Color(0xFFC49332).withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, cellW * 0.035);

    final double margin1 = cellW * 0.28;
    final double margin2 = cellW * 0.44;

    canvas.drawRRect(
      RRect.fromRectAndRadius(boardRect.deflate(margin1), const Radius.circular(4)),
      outerGold,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(boardRect.deflate(margin2), const Radius.circular(3)),
      innerGold,
    );
  }

  // ==========================================================================
  // 3. AUTHENTIC GOLD INLAID TAMIL TYPOGRAPHY
  // ==========================================================================
  void _drawTamilTypography(Canvas canvas, Rect boardRect, double cellW) {
    final TextStyle textStyle = TextStyle(
      fontFamily: 'Noto Sans Tamil',
      fontSize: cellW * 0.88,
      fontWeight: FontWeight.bold,
      color: const Color(0xFFE5B54E),
      shadows: const [
        Shadow(
          offset: Offset(1.2, 1.4),
          blurRadius: 2.0,
          color: Color(0x88000000),
        ),
      ],
    );

    // Top-Left: "தாயம்"
    final TextPainter tlPainter = TextPainter(
      text: TextSpan(text: 'தாயம்', style: textStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    tlPainter.paint(
      canvas,
      Offset(
        boardRect.left + cellW * 1.8,
        boardRect.top + cellW * 0.75,
      ),
    );

    // Top-Right: "விளையாட்டு"
    final TextPainter trPainter = TextPainter(
      text: TextSpan(text: 'விளையாட்டு', style: textStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    trPainter.paint(
      canvas,
      Offset(
        boardRect.right - trPainter.width - cellW * 1.6,
        boardRect.top + cellW * 0.75,
      ),
    );
  }

  // ==========================================================================
  // 4. TRADITIONAL FLORAL BRASS FILIGREE (BOTTOM CORNERS)
  // ==========================================================================
  void _drawFloralFiligree(Canvas canvas, Rect boardRect, double cellW) {
    final Paint filigreePaint = Paint()
      ..color = const Color(0xFFD9A843).withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;

    final double size = cellW * 1.2;

    // Bottom-Left
    final Offset blCenter = Offset(
      boardRect.left + cellW * 1.6,
      boardRect.bottom - cellW * 1.6,
    );
    _drawFloralMotif(canvas, blCenter, size, filigreePaint);

    // Bottom-Right
    final Offset brCenter = Offset(
      boardRect.right - cellW * 1.6,
      boardRect.bottom - cellW * 1.6,
    );
    _drawFloralMotif(canvas, brCenter, size, filigreePaint);
  }

  void _drawFloralMotif(Canvas canvas, Offset center, double size, Paint paint) {
    // 3-leaf traditional trefoil leaf emblem
    for (int i = 0; i < 3; i++) {
      final double angle = i * 2 * math.pi / 3 - math.pi / 2;
      final Offset leafCenter = center + Offset(math.cos(angle) * size * 0.45, math.sin(angle) * size * 0.45);

      final Path leaf = Path();
      leaf.moveTo(center.dx, center.dy);
      leaf.quadraticBezierTo(
        leafCenter.dx + math.cos(angle + math.pi / 2) * size * 0.28,
        leafCenter.dy + math.sin(angle + math.pi / 2) * size * 0.28,
        leafCenter.dx,
        leafCenter.dy,
      );
      leaf.quadraticBezierTo(
        leafCenter.dx + math.cos(angle - math.pi / 2) * size * 0.28,
        leafCenter.dy + math.sin(angle - math.pi / 2) * size * 0.28,
        center.dx,
        center.dy,
      );
      canvas.drawPath(leaf, paint);
    }
    // Center ring & bead
    canvas.drawCircle(center, size * 0.12, paint);
    canvas.drawCircle(center, size * 0.05, Paint()..color = const Color(0xFFD9A843));
  }

  // ==========================================================================
  // 5. CAST BRASS CORNER BRACKETS WITH RIVET DETAILS
  // ==========================================================================
  void _drawBrassCorners(Canvas canvas, Rect boardRect, double cellW) {
    final double bracketSize = cellW * 1.55;
    final Paint borderPaint = Paint()
      ..color = const Color(0xFF4A3508)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    void drawOneCorner(Offset corner, Alignment align) {
      final double signX = align.x;
      final double signY = align.y;

      final Path path = Path();
      path.moveTo(corner.dx, corner.dy);
      path.lineTo(corner.dx + signX * bracketSize, corner.dy);
      path.lineTo(corner.dx + signX * bracketSize, corner.dy + signY * bracketSize * 0.35);
      path.lineTo(corner.dx + signX * bracketSize * 0.35, corner.dy + signY * bracketSize * 0.35);
      path.lineTo(corner.dx + signX * bracketSize * 0.35, corner.dy + signY * bracketSize);
      path.lineTo(corner.dx, corner.dy + signY * bracketSize);
      path.close();

      final Rect bRect = Rect.fromPoints(corner, corner + Offset(signX * bracketSize, signY * bracketSize));
      final Paint brassPaint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF7DE8A),
            Color(0xFFD4AF37),
            Color(0xFFA67C1E),
          ],
        ).createShader(bRect);

      canvas.drawPath(path, brassPaint);
      canvas.drawPath(path, borderPaint);

      // Rivet pins
      final double r = cellW * 0.07;
      final Offset r1 = corner + Offset(signX * bracketSize * 0.65, signY * bracketSize * 0.17);
      final Offset r2 = corner + Offset(signX * bracketSize * 0.17, signY * bracketSize * 0.65);

      for (final ro in [r1, r2]) {
        // Shadow
        canvas.drawCircle(ro + const Offset(0.8, 0.8), r, Paint()..color = const Color(0x66000000));
        // Brass body
        canvas.drawCircle(ro, r, Paint()..color = const Color(0xFFC49332));
        // Specular highlight
        canvas.drawCircle(ro - Offset(r * 0.3, r * 0.3), r * 0.35, Paint()..color = Colors.white.withValues(alpha: 0.85));
      }
    }

    drawOneCorner(boardRect.topLeft, const Alignment(1, 1));
    drawOneCorner(boardRect.topRight, const Alignment(-1, 1));
    drawOneCorner(boardRect.bottomLeft, const Alignment(1, -1));
    drawOneCorner(boardRect.bottomRight, const Alignment(-1, -1));
  }

  // ==========================================================================
  // 6. 15x15 CRUCIFORM TRACK CELLS & SAFE CELLS
  // ==========================================================================
  void _drawGrid(Canvas canvas, Rect boardRect, double cellW, double cellH) {
    final Paint cellBorder = Paint()
      ..color = const Color(0xFF1E0C04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;

    final Paint mapleFill = Paint()..color = const Color(0xFFF5EACD);

    for (int row = 0; row < _gridSize; row++) {
      for (int col = 0; col < _gridSize; col++) {
        // Skip unused corners
        if (DaayakattaiBoardGeometry.isUnusedCorner(row, col)) continue;

        // Skip 3x3 center HOME arena (drawn separately)
        if (row >= 6 && row <= 8 && col >= 6 && col <= 8) continue;

        final Rect rect = Rect.fromLTWH(
          boardRect.left + col * cellW,
          boardRect.top + row * cellH,
          cellW,
          cellH,
        ).deflate(0.5);

        // Safe cell / junction check
        if (DaayakattaiBoardGeometry.isSafeCrossCell(row, col)) {
          _drawSpecialTrackCell(canvas, rect, row, col, cellBorder);
        } else {
          // Clean light maple wood veneer square
          canvas.drawRect(rect, mapleFill);
          canvas.drawRect(rect, cellBorder);
        }
      }
    }
  }

  void _drawSpecialTrackCell(Canvas canvas, Rect rect, int row, int col, Paint borderPaint) {
    // 1. South Gate (9, 7): Orange with single diagonal dividing slash
    if (row == 9 && col == 7) {
      canvas.drawRect(rect, Paint()..color = const Color(0xFFE85D04));
      final Paint slashPaint = Paint()
        ..color = const Color(0xFF1E0C04)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2.0, rect.width * 0.09);
      canvas.drawLine(rect.topLeft, rect.bottomRight, slashPaint);
      canvas.drawRect(rect, borderPaint);
      return;
    }

    // 2. The 4 Inner Junction Corners (5,5), (5,9), (9,5), (9,9)
    if ((row == 5 || row == 9) && (col == 5 || col == 9)) {
      Color topBottomColor;
      Color leftRightColor;

      if (row == 5 && col == 5) {
        topBottomColor = const Color(0xFF7B2CBF); // Purple
        leftRightColor = const Color(0xFFD62E2E); // Red
      } else if (row == 5 && col == 9) {
        topBottomColor = const Color(0xFF2E9E4F); // Green
        leftRightColor = const Color(0xFFD62E2E); // Red
      } else if (row == 9 && col == 5) {
        topBottomColor = const Color(0xFF7B2CBF); // Purple
        leftRightColor = const Color(0xFFE85D04); // Orange
      } else {
        topBottomColor = const Color(0xFF2E9E4F); // Green
        leftRightColor = const Color(0xFFE85D04); // Orange
      }

      final Offset center = rect.center;

      // Top triangle
      final Path topP = Path()..moveTo(rect.left, rect.top)..lineTo(rect.right, rect.top)..lineTo(center.dx, center.dy)..close();
      canvas.drawPath(topP, Paint()..color = topBottomColor);

      // Bottom triangle
      final Path botP = Path()..moveTo(rect.left, rect.bottom)..lineTo(rect.right, rect.bottom)..lineTo(center.dx, center.dy)..close();
      canvas.drawPath(botP, Paint()..color = topBottomColor);

      // Left triangle
      final Path leftP = Path()..moveTo(rect.left, rect.top)..lineTo(rect.left, rect.bottom)..lineTo(center.dx, center.dy)..close();
      canvas.drawPath(leftP, Paint()..color = leftRightColor);

      // Right triangle
      final Path rightP = Path()..moveTo(rect.right, rect.top)..lineTo(rect.right, rect.bottom)..lineTo(center.dx, center.dy)..close();
      canvas.drawPath(rightP, Paint()..color = leftRightColor);

      // Black diagonal X cross bars
      final Paint xPaint = Paint()
        ..color = const Color(0xFF1E0C04)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2.0, rect.width * 0.08);
      canvas.drawLine(rect.topLeft, rect.bottomRight, xPaint);
      canvas.drawLine(rect.topRight, rect.bottomLeft, xPaint);
      canvas.drawRect(rect, borderPaint);
      return;
    }

    // 3. Regular Safe Cells (Tips & Gates) with full color fill & black diagonal X
    Color fillColor = const Color(0xFFD62E2E);
    if ((row == 0 && col == 7) || (row == 5 && col == 7)) {
      fillColor = const Color(0xFFD62E2E); // North Red
    } else if ((row == 7 && col == 0) || (row == 7 && col == 5)) {
      fillColor = const Color(0xFF7B2CBF); // West Purple
    } else if ((row == 7 && col == 14) || (row == 7 && col == 9)) {
      fillColor = const Color(0xFF2E9E4F); // East Green
    } else if (row == 14 && col == 7) {
      fillColor = const Color(0xFFE85D04); // South Orange
    }

    canvas.drawRect(rect, Paint()..color = fillColor);

    final Paint xPaint = Paint()
      ..color = const Color(0xFF1E0C04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.0, rect.width * 0.085);
    canvas.drawLine(rect.topLeft, rect.bottomRight, xPaint);
    canvas.drawLine(rect.topRight, rect.bottomLeft, xPaint);
    canvas.drawRect(rect, borderPaint);
  }

  // ==========================================================================
  // 7. CENTER 3x3 HOME ARENA
  // ==========================================================================
  void _drawCenterHome(Canvas canvas, Rect boardRect, double cellW, double cellH) {
    final Rect homeRect = Rect.fromLTWH(
      boardRect.left + 6 * cellW,
      boardRect.top + 6 * cellH,
      3 * cellW,
      3 * cellH,
    ).deflate(0.5);

    // Continuous light maple veneer
    canvas.drawRect(homeRect, Paint()..color = const Color(0xFFF5EACD));

    // Corner-to-corner diagonal dividing lines forming 4 quadrant triangles
    final Paint linePaint = Paint()
      ..color = const Color(0xFF1E0C04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    canvas.drawLine(homeRect.topLeft, homeRect.bottomRight, linePaint);
    canvas.drawLine(homeRect.topRight, homeRect.bottomLeft, linePaint);
    canvas.drawRect(homeRect, linePaint);
  }

  // ==========================================================================
  // 8. 3D GLASS MARBLES (PAWNS) WITH REFRACTIONS & SPECULAR HIGHLIGHTS
  // ==========================================================================
  void _drawPieces(Canvas canvas, Rect boardRect, double cellW, double cellH) {
    final Map<Offset, List<MapEntry<String, Piece>>> piecesByCell = {};

    for (final player in game.players) {
      for (final piece in player.pieces) {
        final key = '${player.id}-${piece.id}';
        Offset center;

        if (piece.state == PieceState.home) {
          center = DaayakattaiBoardGeometry.homePieceOffset(boardRect, player.id, piece.id);
        } else {
          final coord = piece.coordinate;
          if (coord == null) continue;
          center = DaayakattaiBoardGeometry.cellCenter(boardRect, coord.x, coord.y);
        }

        // Interpolate moving piece
        if (key == movingPieceKey && moveFromCell != null && moveToCell != null) {
          final Offset fromCenter = moveFromCell!.x == -1
              ? DaayakattaiBoardGeometry.homePieceOffset(boardRect, player.id, piece.id)
              : DaayakattaiBoardGeometry.cellCenter(boardRect, moveFromCell!.x, moveFromCell!.y);
          final Offset toCenter = moveToCell!.x == -2
              ? DaayakattaiBoardGeometry.cellCenter(boardRect, 7, 7)
              : DaayakattaiBoardGeometry.cellCenter(boardRect, moveToCell!.x, moveToCell!.y);
          center = Offset.lerp(fromCenter, toCenter, moveProgress.clamp(0.0, 1.0))!;
        }

        if (piece.state == PieceState.outer || piece.state == PieceState.inner) {
          piecesByCell.putIfAbsent(center, () => []).add(MapEntry(key, piece));
        } else {
          final double radius = cellW * 0.36;
          final Color marbleColor = _teamColor(player.teamId);
          final bool isSelected = validPieceKeys.contains(key);
          _drawGlassMarble(canvas, center, radius, marbleColor, isSelected);
        }
      }
    }

    // Stacking offset separation for track pieces
    piecesByCell.forEach((baseCenter, entries) {
      for (int i = 0; i < entries.length; i++) {
        final key = entries[i].key;
        final piece = entries[i].value;
        final double stackOffset = (i - (entries.length - 1) / 2.0) * cellW * 0.22;
        final Offset pieceCenter = baseCenter + Offset(stackOffset, stackOffset);

        final double radius = cellW * 0.34;
        final Color marbleColor = _teamColor(piece.owner.teamId);
        final bool isSelected = validPieceKeys.contains(key);

        _drawGlassMarble(canvas, pieceCenter, radius, marbleColor, isSelected);
      }
    });
  }

  void _drawGlassMarble(Canvas canvas, Offset center, double r, Color marbleColor, bool selected) {
    // 1. Soft directional contact drop shadow
    final Paint shadowPaint = Paint()
      ..color = const Color(0x66000000)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.35);
    canvas.drawOval(
      Rect.fromCenter(center: center + Offset(r * 0.18, r * 0.22), width: r * 1.85, height: r * 0.95),
      shadowPaint,
    );

    // 2. Selection pulsating aura
    if (selected) {
      final double p = pulse.clamp(0.0, 1.0);
      final Paint glowPaint = Paint()
        ..color = const Color(0xFF00E676).withValues(alpha: 0.35 + 0.45 * p)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 5.0 + 4.0 * p);
      canvas.drawCircle(center, r * 1.45, glowPaint);

      final Paint ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = const Color(0xFF00E676).withValues(alpha: 0.75 + 0.25 * p);
      canvas.drawCircle(center, r * 1.15, ringPaint);
    }

    // 3. Spherical glass body with 4-stop translucent radial gradient
    final Paint glassPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.35, -0.35),
        radius: 1.15,
        colors: [
          _lightenColor(marbleColor, 0.45),
          marbleColor,
          _darkenColor(marbleColor, 0.25),
          _darkenColor(marbleColor, 0.6),
        ],
        stops: const [0.0, 0.45, 0.8, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: r));
    canvas.drawCircle(center, r, glassPaint);

    // 4. Internal colored glass swirl / marble refraction
    final Paint swirlPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.16
      ..color = Colors.white.withValues(alpha: 0.22);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r * 0.62),
      -math.pi * 0.25,
      math.pi * 1.3,
      false,
      swirlPaint,
    );

    // 5. Broad soft ambient highlight
    final Paint highlightPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.45, -0.45),
        radius: 0.6,
        colors: [
          Colors.white.withValues(alpha: 0.55),
          Colors.white.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: r));
    canvas.drawCircle(center, r, highlightPaint);

    // 6. Crisp bright specular pinpoint reflection
    final Paint specularPaint = Paint()..color = Colors.white.withValues(alpha: 0.95);
    canvas.drawCircle(center + Offset(-r * 0.32, -r * 0.32), r * 0.18, specularPaint);

    // Subtle edge rim definition
    final Paint rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = Colors.white.withValues(alpha: 0.25);
    canvas.drawCircle(center, r, rimPaint);
  }

  Color _teamColor(int teamId) {
    switch (teamId) {
      case 0: // Emerald Green
        return const Color(0xFF1B5E20);
      case 1: // Cobalt Blue
        return const Color(0xFF1565C0);
      case 2: // Fiery Amber / Orange
        return const Color(0xFFE65100);
      case 3: // Obsidian / Ruby
        return const Color(0xFFB71C1C);
      default:
        return const Color(0xFF1B5E20);
    }
  }

  Color _lightenColor(Color color, double amount) {
    final hsl = HSLColor.fromColor(color);
    return hsl.withLightness((hsl.lightness + amount).clamp(0.0, 1.0)).toColor();
  }

  Color _darkenColor(Color color, double amount) {
    final hsl = HSLColor.fromColor(color);
    return hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0)).toColor();
  }

  @override
  bool shouldRepaint(covariant DaayakattaiBoardPainter oldDelegate) {
    return pulse != oldDelegate.pulse ||
        moveProgress != oldDelegate.moveProgress ||
        movingPieceKey != oldDelegate.movingPieceKey ||
        validPieceKeys.length != oldDelegate.validPieceKeys.length;
  }
}
"""

with open(BOARD_FILE, "r", encoding="utf-8") as f:
    cur_board = f.read()

# Replace painter class in BOARD_FILE
import re
new_board = re.sub(
    r"class DaayakattaiBoardPainter extends CustomPainter \{.*?\nclass DaayakattaiBoard extends StatefulWidget",
    masterpiece_painter.strip() + "\n\nclass DaayakattaiBoard extends StatefulWidget",
    cur_board,
    flags=re.DOTALL
)

with open(BOARD_FILE, "w", encoding="utf-8") as f:
    f.write(new_board)

print(f"Successfully fused Masterpiece Painter into {BOARD_FILE} ({len(new_board)} bytes).")
