import os
import sys
import re

ROOT_DIR = r"c:\Users\visha\Desktop\Dayyakattai"
BOARD_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "daayakattai_board.dart")

with open(BOARD_FILE, "r", encoding="utf-8") as f:
    code = f.read()

print("Original board code length:", len(code))

# 1. Update DaayakattaiBoardPainter paint method to call _drawPlayerYards
old_paint = """    _drawBrassCornerBrackets(canvas, boardRect, cellW);
    _drawGridCells(canvas, boardRect, cellW, cellH);
    _drawCenterHomeSquare(canvas, boardRect, cellW, cellH);
    _drawPieces(canvas, boardRect, cellW, cellH);"""

new_paint = """    _drawBrassCornerBrackets(canvas, boardRect, cellW);
    _drawPlayerYards(canvas, boardRect, cellW, cellH);
    _drawGridCells(canvas, boardRect, cellW, cellH);
    _drawCenterHomeSquare(canvas, boardRect, cellW, cellH);
    _drawPieces(canvas, boardRect, cellW, cellH);"""

if old_paint in code:
    code = code.replace(old_paint, new_paint)
    print("Updated paint() to call _drawPlayerYards")
else:
    print("Warning: old_paint not found")

# 2. Add _drawPlayerYards definition right before _drawGridCells
draw_yards_code = """  void _drawPlayerYards(Canvas canvas, Rect boardRect, double cellW, double cellH) {
    final activeTeamId = game.currentPlayer.teamId % 4;
    final yardSize = cellW * 4.2;

    for (int tId = 0; tId < 4; tId++) {
      Rect yardRect;
      switch (tId) {
        case 0: // North / Top-Left
          yardRect = Rect.fromLTWH(boardRect.left + cellW * 0.4, boardRect.top + cellH * 0.4, yardSize, yardSize);
          break;
        case 1: // East / Top-Right
          yardRect = Rect.fromLTWH(boardRect.right - yardSize - cellW * 0.4, boardRect.top + cellH * 0.4, yardSize, yardSize);
          break;
        case 2: // South / Bottom-Right
          yardRect = Rect.fromLTWH(boardRect.right - yardSize - cellW * 0.4, boardRect.bottom - yardSize - cellH * 0.4, yardSize, yardSize);
          break;
        case 3: // West / Bottom-Left
        default:
          yardRect = Rect.fromLTWH(boardRect.left + cellW * 0.4, boardRect.bottom - yardSize - cellH * 0.4, yardSize, yardSize);
          break;
      }

      final teamColor = DaayakattaiBoardGeometry.teamColor(tId);
      final isActive = (tId == activeTeamId);

      // Yard wood inlay circular base
      final Paint yardBasePaint = Paint()
        ..color = isActive ? teamColor.withOpacity(0.18 + 0.12 * pulse) : const Color(0xFF1E0D05).withOpacity(0.4)
        ..style = PaintingStyle.fill;
      canvas.drawRRect(RRect.fromRectAndRadius(yardRect, Radius.circular(cellW * 0.6)), yardBasePaint);

      // Yard border
      final Paint yardBorderPaint = Paint()
        ..color = isActive ? teamColor.withOpacity(0.85) : _goldInlay.withOpacity(0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = isActive ? 2.5 + 1.5 * pulse : 1.0;
      canvas.drawRRect(RRect.fromRectAndRadius(yardRect, Radius.circular(cellW * 0.6)), yardBorderPaint);

      if (isActive) {
        // Glowing active aura
        final Paint auraPaint = Paint()
          ..color = teamColor.withOpacity(0.25 + 0.25 * pulse)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.0 + 3.0 * pulse
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6.0 + 4.0 * pulse);
        canvas.drawRRect(RRect.fromRectAndRadius(yardRect, Radius.circular(cellW * 0.6)), auraPaint);

        // Active Player Label
        final TextPainter turnTextPainter = TextPainter(
          text: TextSpan(
            text: '👉 YOUR TURN / உங்கள் முறை',
            style: TextStyle(
              color: const Color(0xFFFFD700),
              fontSize: cellW * 0.38,
              fontWeight: FontWeight.bold,
              shadows: const [
                Shadow(color: Colors.black, blurRadius: 4, offset: Offset(0, 1.5)),
              ],
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();

        final double textY = (tId == 0 || tId == 1) ? yardRect.bottom - cellW * 0.6 : yardRect.top + cellW * 0.15;
        final double textX = yardRect.left + (yardRect.width - turnTextPainter.width) / 2.0;
        turnTextPainter.paint(canvas, Offset(textX, textY));
      }
    }
  }

"""

if "void _drawGridCells(" in code:
    code = code.replace("  void _drawGridCells(", draw_yards_code + "  void _drawGridCells(")
    print("Inserted _drawPlayerYards before _drawGridCells")
else:
    print("Warning: void _drawGridCells( not found")

# 3. Replace _drawPieces and _drawMarble with high-impact highlights and landing target indicators
old_draw_pieces_marble = """        if (piece.state == PieceState.outer || piece.state == PieceState.inner) {
          piecesByCell.putIfAbsent(center, () => []).add(MapEntry(key, piece));
        } else {
          final double radius = cellW * 0.35;
          final Color marbleColor = _teamColor(player.teamId);
          final bool isSelected = validPieceKeys.contains(key);
          _drawMarble(canvas, center, radius, marbleColor, isSelected);
        }
      }
    }

    // Draw stacked pieces with fractional offset separation
    piecesByCell.forEach((baseCenter, entries) {
      for (int i = 0; i < entries.length; i++) {
        final key = entries[i].key;
        final piece = entries[i].value;
        final double stackOffset = (i - (entries.length - 1) / 2.0) * cellW * 0.22;
        final Offset pieceCenter = baseCenter + Offset(stackOffset, stackOffset);

        final double radius = cellW * 0.32;
        final Color marbleColor = _teamColor(piece.owner.teamId);
        final bool isSelected = validPieceKeys.contains(key);

        _drawMarble(canvas, pieceCenter, radius, marbleColor, isSelected);
      }
    });
  }

  void _drawMarble(
    Canvas canvas,
    Offset center,
    double r,
    Color marbleColor,
    bool selected, {
    bool skipDefaultShadow = false,
  }) {
    // Selection glow
    if (selected) {
      final Paint glowPaint = Paint()
        ..color = Colors.green.withOpacity(0.5 + 0.3 * pulse)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, r * 1.3, glowPaint);
    }

    // Contact drop shadow (skipped if piece is airborne with detached shadow)
    if (!skipDefaultShadow) {
      final Paint shadowPaint = Paint()
        ..color = Colors.black.withOpacity(0.3)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.2);
      canvas.drawCircle(center + Offset(r * 0.1, r * 0.15), r, shadowPaint);
    }

    // 3D glass marble with radial gradient
    final Paint marblePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, -0.3),
        radius: 1.0,
        colors: [
          marbleColor.withOpacity(0.9),
          marbleColor,
          Color.lerp(marbleColor, Colors.black, 0.4)!,
        ],
        stops: const [0.0, 0.6, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: r));
    canvas.drawCircle(center, r, marblePaint);

    // Inner rim glow for glass translucency
    final Paint rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.12
      ..shader = RadialGradient(
        colors: [Colors.transparent, Colors.white.withOpacity(0.35)],
        stops: const [0.7, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: r));
    canvas.drawCircle(center, r * 0.94, rimPaint);

    // Primary specular highlight (top-left)
    final Paint highlightPaint = Paint()
      ..color = Colors.white.withOpacity(0.85)
      ..style = PaintingStyle.fill;
    canvas.drawOval(
      Rect.fromCenter(
        center: center - Offset(r * 0.32, r * 0.32),
        width: r * 0.55,
        height: r * 0.32,
      ),
      highlightPaint,
    );

    // Secondary subtle bounce light (bottom-right)
    final Paint bouncePaint = Paint()
      ..color = Colors.white.withOpacity(0.2)
      ..style = PaintingStyle.fill;
    canvas.drawOval(
      Rect.fromCenter(
        center: center + Offset(r * 0.25, r * 0.25),
        width: r * 0.35,
        height: r * 0.18,
      ),
      bouncePaint,
    );
  }"""

new_draw_pieces_marble = """        if (piece.state == PieceState.outer || piece.state == PieceState.inner) {
          piecesByCell.putIfAbsent(center, () => []).add(MapEntry(key, piece));
        } else {
          final double radius = cellW * 0.35;
          final Color marbleColor = _teamColor(player.teamId);
          final bool isSelected = validPieceKeys.contains(key);

          // If movable piece at home, also highlight destination gate cell on board
          if (isSelected) {
            final gateCoord = Board.coordinateAt(player.startOuterIndex);
            final gateCenter = DaayakattaiBoardGeometry.cellCenter(boardRect, gateCoord.x, gateCoord.y);
            final Paint gateTargetPaint = Paint()
              ..color = const Color(0xFFFFD700).withOpacity(0.4 + 0.3 * pulse)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3.0);
            canvas.drawCircle(gateCenter, cellW * (0.35 + 0.15 * pulse), gateTargetPaint);
          }

          _drawMarble(canvas, center, radius, marbleColor, isSelected, pulseValue: pulse);
        }
      }
    }

    // Draw stacked pieces with fractional offset separation
    piecesByCell.forEach((baseCenter, entries) {
      for (int i = 0; i < entries.length; i++) {
        final key = entries[i].key;
        final piece = entries[i].value;
        final double stackOffset = (i - (entries.length - 1) / 2.0) * cellW * 0.22;
        final Offset pieceCenter = baseCenter + Offset(stackOffset, stackOffset);

        final double radius = cellW * 0.32;
        final Color marbleColor = _teamColor(piece.owner.teamId);
        final bool isSelected = validPieceKeys.contains(key);

        _drawMarble(canvas, pieceCenter, radius, marbleColor, isSelected, pulseValue: pulse);
      }
    });
  }

  void _drawMarble(
    Canvas canvas,
    Offset center,
    double r,
    Color marbleColor,
    bool selected, {
    double pulseValue = 0.0,
    bool skipDefaultShadow = false,
  }) {
    // Stunning Radiant Selection Halo & Bouncing Pointer for Movable Pieces
    if (selected) {
      // 1. Soft radial gold/cyan gradient aura
      final Paint auraPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFD700).withOpacity(0.65 + 0.25 * pulseValue),
            const Color(0xFF00E5FF).withOpacity(0.35 * pulseValue),
            Colors.transparent,
          ],
          stops: const [0.0, 0.65, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: r * 2.2));
      canvas.drawCircle(center, r * 2.2, auraPaint);

      // 2. High-contrast pulsing beacon ring
      final Paint beaconPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..color = Color.lerp(const Color(0xFFFFD700), const Color(0xFF00E5FF), pulseValue)!
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
      canvas.drawCircle(center, r * (1.35 + 0.35 * pulseValue), beaconPaint);

      // 3. Bouncing pointer arrow above marble
      final double bounceDy = -r * (1.4 + 0.35 * math.sin(pulseValue * math.pi));
      final Path pointerPath = Path()
        ..moveTo(center.dx, center.dy + bounceDy)
        ..lineTo(center.dx - r * 0.35, center.dy + bounceDy - r * 0.45)
        ..lineTo(center.dx + r * 0.35, center.dy + bounceDy - r * 0.45)
        ..close();
      final Paint pointerPaint = Paint()
        ..color = const Color(0xFFFFD700)
        ..style = PaintingStyle.fill;
      canvas.drawPath(pointerPath, pointerPaint);
    }

    // Contact drop shadow (skipped if piece is airborne with detached shadow)
    if (!skipDefaultShadow) {
      final Paint shadowPaint = Paint()
        ..color = Colors.black.withOpacity(0.3)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.2);
      canvas.drawCircle(center + Offset(r * 0.1, r * 0.15), r, shadowPaint);
    }

    // 3D glass marble with radial gradient
    final Paint marblePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, -0.3),
        radius: 1.0,
        colors: [
          marbleColor.withOpacity(0.9),
          marbleColor,
          Color.lerp(marbleColor, Colors.black, 0.4)!,
        ],
        stops: const [0.0, 0.6, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: r));
    canvas.drawCircle(center, r, marblePaint);

    // Inner rim glow for glass translucency
    final Paint rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.12
      ..shader = RadialGradient(
        colors: [Colors.transparent, Colors.white.withOpacity(0.35)],
        stops: const [0.7, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: r));
    canvas.drawCircle(center, r * 0.94, rimPaint);

    // Primary specular highlight (top-left)
    final Paint highlightPaint = Paint()
      ..color = Colors.white.withOpacity(0.85)
      ..style = PaintingStyle.fill;
    canvas.drawOval(
      Rect.fromCenter(
        center: center - Offset(r * 0.32, r * 0.32),
        width: r * 0.55,
        height: r * 0.32,
      ),
      highlightPaint,
    );

    // Secondary subtle bounce light (bottom-right)
    final Paint bouncePaint = Paint()
      ..color = Colors.white.withOpacity(0.2)
      ..style = PaintingStyle.fill;
    canvas.drawOval(
      Rect.fromCenter(
        center: center + Offset(r * 0.25, r * 0.25),
        width: r * 0.35,
        height: r * 0.18,
      ),
      bouncePaint,
    );
  }"""

if old_draw_pieces_marble in code:
    code = code.replace(old_draw_pieces_marble, new_draw_pieces_marble)
    print("Replaced _drawPieces and _drawMarble with high-impact highlights and landing markers")
else:
    print("Warning: old_draw_pieces_marble pattern not found")

# 4. Update _updateHighlights to call setState and search for any valid roll
old_update_highlights = """  void _updateHighlights() {
    // Auto-select first pending roll if none selected
    if (_selectedRollValue == null && _game.hasPendingRolls) {
      _selectedRollValue = _game.pendingRolls.first.value;
    }

    // Clear selection if roll is no longer in pending bank
    if (_selectedRollValue != null &&
        !_game.pendingRolls.any((r) => r.value == _selectedRollValue)) {
      _selectedRollValue = _game.hasPendingRolls ? _game.pendingRolls.first.value : null;
    }

    final legalMoves = _game.getLegalMoves(specificRollValue: _selectedRollValue);
    if (legalMoves.isNotEmpty) {
      _validPieceKeys = legalMoves.map((m) => '${_game.currentPlayerIndex}-${m.pieceId}').toSet();
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    } else {
      _validPieceKeys.clear();
      _pulseController.stop();
      _pulseController.value = 0;

      // If player has pending rolls but no legal moves, show notice and auto-skip
      if (_game.hasPendingRolls && !_game.needsRoll) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('காய்களை நகர்த்த வாய்ப்பில்லை — அடுத்த வாய்ப்பு / No legal moves available — skipping roll'),
            backgroundColor: Color(0xFF5A1A1A),
            duration: Duration(seconds: 1),
          ),
        );
        Future.delayed(const Duration(milliseconds: 1400), () {
          if (mounted && _game.hasPendingRolls && !_game.needsRoll) {
            setState(() {
              _game.skipCurrentRoll();
              _selectedRollValue = _game.hasPendingRolls ? _game.pendingRolls.first.value : null;
              _updateHighlights();
            });
          }
        });
      }
    }
  }"""

new_update_highlights = """  void _updateHighlights() {
    if (!mounted) return;

    setState(() {
      // Auto-select first pending roll if none selected
      if (_selectedRollValue == null && _game.hasPendingRolls) {
        _selectedRollValue = _game.pendingRolls.first.value;
      }

      // Clear selection if roll is no longer in pending bank
      if (_selectedRollValue != null &&
          !_game.pendingRolls.any((r) => r.value == _selectedRollValue)) {
        _selectedRollValue = _game.hasPendingRolls ? _game.pendingRolls.first.value : null;
      }

      // If currently selected roll has no legal moves, check if another pending roll has legal moves
      if (_game.hasPendingRolls) {
        final currentMoves = _game.getLegalMoves(specificRollValue: _selectedRollValue);
        if (currentMoves.isEmpty) {
          for (final r in _game.pendingRolls) {
            final altMoves = _game.getLegalMoves(specificRollValue: r.value);
            if (altMoves.isNotEmpty) {
              _selectedRollValue = r.value;
              break;
            }
          }
        }
      }

      final legalMoves = _game.getLegalMoves(specificRollValue: _selectedRollValue);
      if (legalMoves.isNotEmpty) {
        _validPieceKeys = legalMoves.map((m) => '${_game.currentPlayerIndex}-${m.pieceId}').toSet();
        if (!_pulseController.isAnimating) {
          _pulseController.repeat(reverse: true);
        }
      } else {
        _validPieceKeys.clear();
        _pulseController.stop();
        _pulseController.value = 0;

        // If player has pending rolls but no legal moves, show clear explanatory notice
        if (_game.hasPendingRolls && !_game.needsRoll) {
          final allHome = _game.currentPlayer.pieces.every((p) => p.state == PieceState.home);
          final msg = allHome
              ? '🔒 தாயம் (1) அல்லது வைகல் (5) தேவை! / Need 1 or 5 to release coin from base.'
              : 'காய்களை நகர்த்த வாய்ப்பில்லை — அடுத்த வாய்ப்பு / No legal moves available — skipping roll';

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(msg, style: const TextStyle(fontWeight: FontWeight.bold)),
              backgroundColor: const Color(0xFF6B1D1D),
              duration: const Duration(milliseconds: 2200),
            ),
          );

          Future.delayed(const Duration(milliseconds: 2400), () {
            if (mounted && _game.hasPendingRolls && !_game.needsRoll) {
              setState(() {
                _game.skipCurrentRoll();
                _selectedRollValue = _game.hasPendingRolls ? _game.pendingRolls.first.value : null;
                _updateHighlights();
              });
            }
          });
        }
      }
    });
  }"""

if old_update_highlights in code:
    code = code.replace(old_update_highlights, new_update_highlights)
    print("Updated _updateHighlights with setState, multi-roll fallback, and clear lock messaging")
else:
    print("Warning: old_update_highlights not found")

# 5. Update _handleTapUp to allow tapping anywhere in quadrant or on starting gate
old_handle_tap = """    final player = _game.currentPlayer;
    final legalMoves = _game.getLegalMoves(specificRollValue: _selectedRollValue);
    if (legalMoves.isEmpty) return;

    // Check Candidate Pieces with senior-friendly generous hitboxes
    Move? bestMove;
    Piece? bestPiece;
    double minDistance = double.infinity;

    for (final move in legalMoves) {
      final piece = player.pieces[move.pieceId];

      if (piece.state == PieceState.home) {
        // Senior Accessibility: Any tap in the player's home corner quadrant is accepted
        final bool inUnusedCorner = DaayakattaiBoardGeometry.isUnusedCorner(row, col);
        final bool inPlayerQuadrant = (player.teamId == 0 && row <= 5 && col <= 5) ||
            (player.teamId == 1 && row <= 5 && col >= 9) ||
            (player.teamId == 2 && row >= 9 && col >= 9) ||
            (player.teamId == 3 && row >= 9 && col <= 5);

        final Offset homeOffset = DaayakattaiBoardGeometry.homePieceOffset(rect, player.id, piece.id);
        final double distToPiece = (local - homeOffset).distance;

        if ((inUnusedCorner && inPlayerQuadrant) || distToPiece <= cellW * 1.5) {
          if (distToPiece < minDistance) {
            minDistance = distToPiece;
            bestMove = move;
            bestPiece = piece;
          }
        }
      } else {
        // Outer or Inner Track pieces: disambiguate stacked pieces by visual center
        final coord = piece.coordinate;
        if (coord != null) {
          final Offset baseCenter = DaayakattaiBoardGeometry.cellCenter(rect, coord.x, coord.y);

          // Find pieces sharing this same cell for stack offset calculation
          final cellPieces = player.pieces.where((p) => p.coordinate == coord).toList();
          final int pieceIdx = cellPieces.indexOf(piece);
          final double stackOffset = (pieceIdx - (cellPieces.length - 1) / 2.0) * cellW * 0.22;
          final Offset visualCenter = baseCenter + Offset(stackOffset, stackOffset);

          final double dist = (local - visualCenter).distance;
          final bool cellHit = (coord.x == row && coord.y == col);

          if (dist <= cellW * 0.75 || cellHit) {
            if (dist < minDistance) {
              minDistance = dist;
              bestMove = move;
              bestPiece = piece;
            }
          }
        }
      }
    }"""

new_handle_tap = """    final player = _game.currentPlayer;

    // If selected roll has no moves, search if any roll in pending bank has moves
    var legalMoves = _game.getLegalMoves(specificRollValue: _selectedRollValue);
    if (legalMoves.isEmpty) {
      for (final r in _game.pendingRolls) {
        final alt = _game.getLegalMoves(specificRollValue: r.value);
        if (alt.isNotEmpty) {
          _selectedRollValue = r.value;
          legalMoves = alt;
          break;
        }
      }
    }
    if (legalMoves.isEmpty) return;

    final gateCoord = Board.coordinateAt(player.startOuterIndex);
    final bool tappedGateCell = (row == gateCoord.x && col == gateCoord.y);

    // Check Candidate Pieces with senior-friendly generous hitboxes
    Move? bestMove;
    Piece? bestPiece;
    double minDistance = double.infinity;

    for (final move in legalMoves) {
      final piece = player.pieces[move.pieceId];

      if (piece.state == PieceState.home) {
        // Senior Accessibility: Any tap in the player's home corner quadrant OR on starting gate is accepted
        final bool inPlayerQuadrant = (player.teamId == 0 && row <= 5 && col <= 5) ||
            (player.teamId == 1 && row <= 5 && col >= 9) ||
            (player.teamId == 2 && row >= 9 && col >= 9) ||
            (player.teamId == 3 && row >= 9 && col <= 5);

        final Offset homeOffset = DaayakattaiBoardGeometry.homePieceOffset(rect, player.teamId, piece.id);
        final double distToPiece = (local - homeOffset).distance;

        if (inPlayerQuadrant || distToPiece <= cellW * 2.2 || tappedGateCell) {
          if (distToPiece < minDistance) {
            minDistance = distToPiece;
            bestMove = move;
            bestPiece = piece;
          }
        }
      } else {
        // Outer or Inner Track pieces: disambiguate stacked pieces by visual center
        final coord = piece.coordinate;
        if (coord != null) {
          final Offset baseCenter = DaayakattaiBoardGeometry.cellCenter(rect, coord.x, coord.y);

          final cellPieces = player.pieces.where((p) => p.coordinate == coord).toList();
          final int pieceIdx = cellPieces.indexOf(piece);
          final double stackOffset = (pieceIdx - (cellPieces.length - 1) / 2.0) * cellW * 0.22;
          final Offset visualCenter = baseCenter + Offset(stackOffset, stackOffset);

          final double dist = (local - visualCenter).distance;
          final bool cellHit = (coord.x == row && coord.y == col);

          if (dist <= cellW * 0.85 || cellHit) {
            if (dist < minDistance) {
              minDistance = dist;
              bestMove = move;
              bestPiece = piece;
            }
          }
        }
      }
    }"""

if old_handle_tap in code:
    code = code.replace(old_handle_tap, new_handle_tap)
    print("Updated _handleTapUp with automatic roll fallback, starting gate tap, and expanded hitboxes")
else:
    print("Warning: old_handle_tap not found")

# 6. Add Casual Mode Toggle in Top Bar
old_top_bar_actions = """              IconButton(
                icon: const Icon(Icons.bug_report, color: Color(0xFFD9A843)),
                onPressed: _showScenarioTester,
              ),"""

new_top_bar_actions = """              // Casual Mode Toggle (Deploy on Any Roll vs Traditional 1 & 5)
              GestureDetector(
                onTap: () {
                  setState(() {
                    _game.setCasualDeployMode(!_game.casualDeployMode);
                    _updateHighlights();
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        _game.casualDeployMode
                            ? '🚀 எளிய முறை: எந்த எண்ணிலும் காய் புறப்படும் / Casual Mode: Deploy on Any Roll'
                            : '🏛️ பாரம்பரிய முறை: தாயம் (1) அல்லது வைகல் (5) / Traditional: Deploy on 1 or 5',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      backgroundColor: const Color(0xFFD9A843),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _game.casualDeployMode ? const Color(0xFF2E9E4F).withOpacity(0.3) : Colors.transparent,
                    border: Border.all(color: _game.casualDeployMode ? const Color(0xFF2E9E4F) : const Color(0xFFD9A843)),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _game.casualDeployMode ? '🚀 CASUAL' : '🏛️ TRADITIONAL',
                    style: TextStyle(
                      color: _game.casualDeployMode ? const Color(0xFF66BB6A) : const Color(0xFFD9A843),
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                icon: const Icon(Icons.bug_report, color: Color(0xFFD9A843)),
                onPressed: _showScenarioTester,
              ),"""

if old_top_bar_actions in code:
    code = code.replace(old_top_bar_actions, new_top_bar_actions)
    print("Added Casual Mode toggle to top bar")
else:
    print("Warning: old_top_bar_actions not found")

# 7. Add Quick Roll Buttons to Scenario Tester
old_scenario_buttons = """            _buildScenarioButton(
              icon: Icons.warning_amber,
              label: 'Forfeit Forfeiture (3-Strike)',
              onTap: _scenarioForfeitForfeiture,
            ),"""

new_scenario_buttons = """            _buildScenarioButton(
              icon: Icons.casino,
              label: '🎲 Force Roll 1 (தாயம் - Deploy)',
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _game.debugAddPendingRoll(1);
                  _selectedRollValue = 1;
                  _updateHighlights();
                });
              },
            ),
            _buildScenarioButton(
              icon: Icons.looks_5,
              label: '🎲 Force Roll 5 (வைகல் - Deploy)',
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _game.debugAddPendingRoll(5);
                  _selectedRollValue = 5;
                  _updateHighlights();
                });
              },
            ),
            _buildScenarioButton(
              icon: Icons.warning_amber,
              label: 'Forfeit Forfeiture (3-Strike)',
              onTap: _scenarioForfeitForfeiture,
            ),"""

if old_scenario_buttons in code:
    code = code.replace(old_scenario_buttons, new_scenario_buttons)
    print("Added Force Roll 1 & 5 buttons to Scenario Tester")
else:
    print("Warning: old_scenario_buttons not found")

with open(BOARD_FILE, "w", encoding="utf-8") as f:
    f.write(code)

print("Saved updated daayakattai_board.dart. New length:", len(code))
