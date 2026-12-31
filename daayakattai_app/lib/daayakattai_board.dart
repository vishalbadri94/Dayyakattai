import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'daayakattai_engine.dart';
import 'services/daayakattai_storage_service.dart';
import 'services/daayakattai_audio_service.dart';
import 'widgets/dice_animation_widget.dart';
import 'services/daayakattai_share_service.dart';
import 'services/npc_player_service.dart';
import 'widgets/game_help_overlay.dart';

const int _gridSize = 15;

// Table palette: ivory playing cells, restrained brass accents, distinct player colours.

const Color _cellMapleLight = Color(0xFFF7EBD3); // Blond maple wood inlay
const Color _cellMapleDark = Color(0xFFEAD5AE); // Aged maple shading
const Color _cellBorder = Color(0xFF63745B); // Burnt-wood pyrography border

const Color _goldInlay = Color(0xFFD8BB83); // Warm 22k gold inlay

const Color _safeRed = Color(0xFFBA2222); // Vermilion ruby safe cell
const Color _safeBlue = Color(0xFF1565C0); // Sapphire blue safe cell
const Color _safeGreen = Color(0xFF2E7D32); // Emerald green safe cell
const Color _safePurple = Color(0xFF7B1FA2); // Amethyst purple safe cell

enum DaayakattaiTeam { red, blue, green, purple }

extension DaayakattaiTeamX on DaayakattaiTeam {
  Color get color {
    switch (this) {
      case DaayakattaiTeam.red:
        return _safeRed;
      case DaayakattaiTeam.blue:
        return _safeBlue;
      case DaayakattaiTeam.green:
        return _safeGreen;
      case DaayakattaiTeam.purple:
        return _safePurple;
    }
  }

  String get label {
    switch (this) {
      case DaayakattaiTeam.red:
        return 'Red Team';
      case DaayakattaiTeam.blue:
        return 'Blue Team';
      case DaayakattaiTeam.green:
        return 'Green Team';
      case DaayakattaiTeam.purple:
        return 'Purple Team';
    }
  }
}

class DaayakattaiBoardGeometry {
  static const int gridSize = 15;

  static bool isUnusedCorner(int row, int col) {
    // Top-left: row <= 5 && col <= 5 EXCEPT (5,5)
    if (row <= 5 && col <= 5 && !(row == 5 && col == 5)) return true;
    // Top-right: row <= 5 && col >= 9 EXCEPT (5,9)
    if (row <= 5 && col >= 9 && !(row == 5 && col == 9)) return true;
    // Bottom-left: row >= 9 && col <= 5 EXCEPT (9,5)
    if (row >= 9 && col <= 5 && !(row == 9 && col == 5)) return true;
    // Bottom-right: row >= 9 && col >= 9 EXCEPT (9,9)
    if (row >= 9 && col >= 9 && !(row == 9 && col == 9)) return true;
    return false;
  }

  static bool isSafeCrossCell(int row, int col) {
    // Tips
    if ((row == 0 && col == 7) ||
        (row == 7 && col == 0) ||
        (row == 7 && col == 14) ||
        (row == 14 && col == 7)) {
      return true;
    }
    // Gates
    if ((row == 5 && col == 7) ||
        (row == 7 && col == 5) ||
        (row == 7 && col == 9) ||
        (row == 9 && col == 7)) {
      return true;
    }
    // Junctions
    if ((row == 5 && col == 5) ||
        (row == 5 && col == 9) ||
        (row == 9 && col == 5) ||
        (row == 9 && col == 9)) {
      return true;
    }
    return false;
  }

  static Rect boardRect(Size size) {
    final double side = math.min(size.width, size.height) - 16.0;
    if (side <= 0) return Rect.zero;
    return Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: side,
      height: side,
    );
  }

  static Offset cellCenter(Rect boardRect, int row, int col) {
    return Offset(
      boardRect.left + (col + 0.5) * boardRect.width / _gridSize,
      boardRect.top + (row + 0.5) * boardRect.height / _gridSize,
    );
  }

  static Color teamColor(int teamId) {
    switch (teamId % 4) {
      case 0:
        return _safeRed;
      case 1:
        return _safeBlue;
      case 2:
        return _safeGreen;
      case 3:
        return _safePurple;
      default:
        return _safeRed;
    }
  }

  static Offset homePieceOffset(Rect boardRect, int playerId, int pieceId) {
    final double cellW = boardRect.width / _gridSize;
    final double cellH = boardRect.height / _gridSize;

    double cornerCenterX = 0;
    double cornerCenterY = 0;

    final int teamId = playerId % 4;
    switch (teamId) {
      case 0: // Top-Left corner (North / Red)
        cornerCenterX = boardRect.left + 2.5 * cellW;
        cornerCenterY = boardRect.top + 2.5 * cellH;
        break;
      case 1: // Top-Right corner (East / Blue)
        cornerCenterX = boardRect.left + 12.5 * cellW;
        cornerCenterY = boardRect.top + 2.5 * cellH;
        break;
      case 2: // Bottom-Right corner (South / Green)
        cornerCenterX = boardRect.left + 12.5 * cellW;
        cornerCenterY = boardRect.top + 12.5 * cellH;
        break;
      case 3: // Bottom-Left corner (West / Purple)
        cornerCenterX = boardRect.left + 2.5 * cellW;
        cornerCenterY = boardRect.top + 12.5 * cellH;
        break;
    }

    // Support up to 6 coins (3 rows x 2 cols) centered in the 5x5 yard
    final int row = pieceId ~/ 2;
    final int col = pieceId % 2;
    final double dx = (col - 0.5) * cellW * 1.15;
    final double dy = (row - 0.85) * cellH * 1.15;
    return Offset(cornerCenterX + dx, cornerCenterY + dy);
  }
}

Color _teamColor(int teamId) => DaayakattaiBoardGeometry.teamColor(teamId);

class DaayakattaiBoardPainter extends CustomPainter {
  final DaayakattaiGame game;
  final Set<String> validPieceKeys;
  final double pulse;
  final String? movingPieceKey;
  final BoardCoordinate? moveFromCell;
  final List<BoardCoordinate>? moveWaypoints;
  final double moveProgress;
  final BoardCoordinate? destinationHighlight;

  DaayakattaiBoardPainter({
    required this.game,
    required this.validPieceKeys,
    required this.pulse,
    this.movingPieceKey,
    this.moveFromCell,
    this.moveWaypoints,
    this.moveProgress = 0.0,
    this.destinationHighlight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Rect boardRect = DaayakattaiBoardGeometry.boardRect(size);
    final double cellW = boardRect.width / _gridSize;
    final double cellH = boardRect.height / _gridSize;

    _drawTableSurface(canvas, boardRect, cellW);

    _drawPlayerYards(canvas, boardRect, cellW, cellH);
    _drawGridCells(canvas, boardRect, cellW, cellH);
    _drawCenterHomeSquare(canvas, boardRect, cellW, cellH);
    _drawPieces(canvas, boardRect, cellW, cellH);
    _drawDestinationHighlight(canvas, boardRect, cellW, cellH);
  }

  void _drawDestinationHighlight(
      Canvas canvas, Rect boardRect, double cellW, double cellH) {
    if (destinationHighlight == null) return;
    final center = DaayakattaiBoardGeometry.cellCenter(
      boardRect,
      destinationHighlight!.x,
      destinationHighlight!.y,
    );
    final double size = cellW * 0.32;

    // Gold diamond marker
    final Path diamond = Path()
      ..moveTo(center.dx, center.dy - size)
      ..lineTo(center.dx + size, center.dy)
      ..lineTo(center.dx, center.dy + size)
      ..lineTo(center.dx - size, center.dy)
      ..close();

    final Paint glowPaint = Paint()
      ..color = const Color(0xFFFFD700).withValues(alpha: 0.5 + 0.3 * pulse)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4.0 + 2.0 * pulse);
    canvas.drawPath(diamond, glowPaint);

    final Paint fillPaint = Paint()
      ..color = const Color(0xFFFFD700).withValues(alpha: 0.85);
    canvas.drawPath(diamond, fillPaint);

    final Paint borderPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawPath(diamond, borderPaint);
  }

  void _drawTableSurface(Canvas canvas, Rect boardRect, double cellW) {
    final surface =
        RRect.fromRectAndRadius(boardRect, Radius.circular(cellW * .55));
    canvas.drawRRect(surface, Paint()..color = const Color(0xFF21483C));
    canvas.drawRRect(
        surface.deflate(cellW * .12),
        Paint()
          ..color = const Color(0xFF6A8265)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);
  }

  void _drawPlayerYards(
      Canvas canvas, Rect boardRect, double cellW, double cellH) {
    final activeArm = game.currentPlayer.armIndex % 4;
    final activeColour = _teamColor(game.currentPlayer.teamId);
    final home = Rect.fromLTWH(
        boardRect.left + (activeArm == 0 || activeArm == 3 ? .18 : 9.3) * cellW,
        boardRect.top + (activeArm < 2 ? .18 : 9.3) * cellH,
        5.5 * cellW,
        5.5 * cellH);
    final highlight =
        RRect.fromRectAndRadius(home, Radius.circular(cellW * .45));
    canvas.drawRRect(
        highlight, Paint()..color = activeColour.withValues(alpha: .22));
    canvas.drawRRect(
        highlight,
        Paint()
          ..color = _goldInlay
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(2.5, cellW * .065));
    for (int arm = 0; arm < 4; arm++) {
      final colour = DaayakattaiBoardGeometry.teamColor(arm);
      final active = arm == game.currentPlayer.armIndex % 4;
      for (int piece = 0; piece < game.coinsPerPlayer; piece++) {
        final center =
            DaayakattaiBoardGeometry.homePieceOffset(boardRect, arm, piece);
        canvas.drawCircle(
            center, cellW * .47, Paint()..color = const Color(0xFF16362C));
        canvas.drawCircle(
            center,
            cellW * .47,
            Paint()
              ..color = active
                  ? colour.withValues(alpha: .8)
                  : const Color(0xFF4E6B57)
              ..style = PaintingStyle.stroke
              ..strokeWidth = active ? 1.8 : 1);
      }
    }
  }

  void _drawGridCells(
      Canvas canvas, Rect boardRect, double cellW, double cellH) {
    for (int row = 0; row < _gridSize; row++) {
      for (int col = 0; col < _gridSize; col++) {
        // Skip unused corners
        if (DaayakattaiBoardGeometry.isUnusedCorner(row, col)) {
          continue;
        }

        // Skip center home square (rows 6-8, cols 6-8)
        if (row >= 6 && row <= 8 && col >= 6 && col <= 8) {
          continue;
        }

        final Rect cellRect = Rect.fromLTWH(
          boardRect.left + col * cellW,
          boardRect.top + row * cellH,
          cellW,
          cellH,
        ).deflate(0.5);

        final Paint cellPaint = Paint();
        final Paint borderPaint = Paint()
          ..color = _cellBorder
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2;

        // Check for safe cells / junctions
        if (DaayakattaiBoardGeometry.isSafeCrossCell(row, col)) {
          Color safeColor;
          if ((row == 0 && col == 7) || (row == 5 && col == 7)) {
            safeColor = _safeRed;
          } else if ((row == 7 && col == 0) || (row == 7 && col == 5)) {
            safeColor = _safePurple;
          } else if ((row == 7 && col == 9) || (row == 7 && col == 14)) {
            safeColor = _safeBlue;
          } else if ((row == 14 && col == 7) || (row == 9 && col == 7)) {
            safeColor = _safeGreen;
          } else if (row == 5 && col == 5) {
            // Dual-color junction (Purple & Red)
            cellPaint.shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_safePurple, _safeRed],
            ).createShader(cellRect);
            canvas.drawRect(cellRect, cellPaint);
            _drawDiagonalX(canvas, cellRect);
            canvas.drawRect(cellRect, borderPaint);
            continue;
          } else if (row == 5 && col == 9) {
            // Dual-color junction (Blue & Red)
            cellPaint.shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_safeBlue, _safeRed],
            ).createShader(cellRect);
            canvas.drawRect(cellRect, cellPaint);
            _drawDiagonalX(canvas, cellRect);
            canvas.drawRect(cellRect, borderPaint);
            continue;
          } else if (row == 9 && col == 5) {
            // Dual-color junction (Purple & Green)
            cellPaint.shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_safePurple, _safeGreen],
            ).createShader(cellRect);
            canvas.drawRect(cellRect, cellPaint);
            _drawDiagonalX(canvas, cellRect);
            canvas.drawRect(cellRect, borderPaint);
            continue;
          } else if (row == 9 && col == 9) {
            // Dual-color junction (Blue & Green)
            cellPaint.shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_safeBlue, _safeGreen],
            ).createShader(cellRect);
            canvas.drawRect(cellRect, cellPaint);
            _drawDiagonalX(canvas, cellRect);
            canvas.drawRect(cellRect, borderPaint);
            continue;
          } else {
            safeColor = _cellMapleLight;
          }

          cellPaint.color = safeColor;
          canvas.drawRect(cellRect, cellPaint);
          _drawDiagonalX(canvas, cellRect);
        } else {
          // Regular cell - warm blond maple wood veneer inlay
          cellPaint.shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: const [_cellMapleLight, _cellMapleDark],
          ).createShader(cellRect);
          canvas.drawRect(cellRect, cellPaint);
        }

        // Draw crisp burnt-wood pyrography cell boundary
        canvas.drawRect(cellRect, borderPaint);
      }
    }
  }

  void _drawDiagonalX(Canvas canvas, Rect cellRect) {
    // Burnt-wood dark X
    final Paint darkXPaint = Paint()
      ..color = _cellBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawLine(cellRect.topLeft, cellRect.bottomRight, darkXPaint);
    canvas.drawLine(cellRect.topRight, cellRect.bottomLeft, darkXPaint);

    // Fine gold center filament
    final Paint goldXPaint = Paint()
      ..color = _goldInlay.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    canvas.drawLine(cellRect.topLeft, cellRect.bottomRight, goldXPaint);
    canvas.drawLine(cellRect.topRight, cellRect.bottomLeft, goldXPaint);
  }

  void _drawCenterHomeSquare(
      Canvas canvas, Rect boardRect, double cellW, double cellH) {
    final rect = Rect.fromLTWH(boardRect.left + 6 * cellW,
            boardRect.top + 6 * cellH, 3 * cellW, 3 * cellH)
        .deflate(.5);
    canvas.drawRect(rect, Paint()..color = const Color(0xFFE5D3AA));
    canvas.drawRect(
        rect,
        Paint()
          ..color = _cellBorder
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);
    final paint = Paint()
      ..color = const Color(0xFF526A50)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, cellW * .04);
    for (int petal = 0; petal < 8; petal++) {
      final angle = petal * math.pi / 4;
      final center =
          rect.center + Offset(math.cos(angle), math.sin(angle)) * cellW * .38;
      canvas.drawCircle(center, cellW * .26, paint);
    }
    canvas.drawCircle(
        rect.center, cellW * .18, Paint()..color = const Color(0xFF526A50));
  }

  void _drawPieces(Canvas canvas, Rect boardRect, double cellW, double cellH) {
    // Group pieces by cell center for stacking
    final Map<Offset, List<MapEntry<String, Piece>>> piecesByCell = {};

    for (final player in game.players) {
      for (final piece in player.pieces) {
        final key = '${player.id}-${piece.id}';
        Offset center;
        if (piece.state == PieceState.home) {
          center = DaayakattaiBoardGeometry.homePieceOffset(
              boardRect, player.armIndex, piece.id);
        } else if (piece.state == PieceState.finished) {
          final coord = piece.coordinate ?? player.endGateCoordinate;
          center =
              DaayakattaiBoardGeometry.cellCenter(boardRect, coord.x, coord.y);
        } else {
          final coord = piece.coordinate;
          if (coord == null) continue;
          center =
              DaayakattaiBoardGeometry.cellCenter(boardRect, coord.x, coord.y);
        }

        // Handle moving piece physical cell-by-cell hopping along waypoints
        if (key == movingPieceKey &&
            moveFromCell != null &&
            moveWaypoints != null &&
            moveWaypoints!.isNotEmpty) {
          final Offset startOffset = moveFromCell!.x == -1
              ? DaayakattaiBoardGeometry.homePieceOffset(
                  boardRect, player.armIndex, piece.id)
              : DaayakattaiBoardGeometry.cellCenter(
                  boardRect, moveFromCell!.x, moveFromCell!.y);

          final List<Offset> trajectory = [startOffset];
          for (final coord in moveWaypoints!) {
            if (coord.x == -2) {
              trajectory.add(DaayakattaiBoardGeometry.cellCenter(boardRect,
                  player.endGateCoordinate.x, player.endGateCoordinate.y));
            } else {
              trajectory.add(DaayakattaiBoardGeometry.cellCenter(
                  boardRect, coord.x, coord.y));
            }
          }

          if (trajectory.length <= 1) {
            center = startOffset;
          } else {
            final int segments = trajectory.length - 1;
            final double t = moveProgress.clamp(0.0, 1.0);
            final int segIdx = (t * segments).floor().clamp(0, segments - 1);
            final double localProgress = (t * segments) - segIdx;

            // Ground floor anchor on wood surface
            final Offset groundPos = Offset.lerp(
              trajectory[segIdx],
              trajectory[segIdx + 1],
              localProgress,
            )!;

            // Parabolic vertical hop arc: z = 4 * apex * p * (1 - p)
            final double hopApex = cellW * 0.70;
            final double hopHeight =
                4.0 * hopApex * localProgress * (1.0 - localProgress);

            // Marble airborne center
            center = groundPos - Offset(0, hopHeight);

            // Airborne scale
            final double baseR = cellW * 0.35;
            final double scaledR =
                baseR * (1.0 + 0.15 * math.sin(localProgress * math.pi));

            // Dynamic ground-anchored drop shadow
            final Offset shadowAnchor = groundPos +
                Offset(scaledR * 0.15, scaledR * 0.20 + hopHeight * 0.15);
            final double shadowBlur = (scaledR * 0.25) + hopHeight * 0.3;
            final double shadowOpacity =
                (0.32 - 0.10 * (hopHeight / hopApex)).clamp(0.12, 0.35);

            final Paint shadowPaint = Paint()
              ..color = Colors.black.withOpacity(shadowOpacity)
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, shadowBlur);
            canvas.drawOval(
              Rect.fromCenter(
                center: shadowAnchor,
                width: scaledR * 1.8,
                height: scaledR * 0.9,
              ),
              shadowPaint,
            );

            // Render 3D glass marble at airborne center
            final Color marbleColor = _teamColor(player.teamId);
            final bool isSelected = validPieceKeys.contains(key);
            _drawMarble(canvas, center, scaledR, marbleColor, isSelected,
                skipDefaultShadow: true);
            continue;
          }
        }

        if (piece.state == PieceState.outer ||
            piece.state == PieceState.inner) {
          piecesByCell.putIfAbsent(center, () => []).add(MapEntry(key, piece));
        } else {
          final double radius = cellW * 0.35;
          final Color marbleColor = _teamColor(player.teamId);
          final bool isSelected = validPieceKeys.contains(key);

          // If movable piece at home, also highlight destination gate cell on board
          if (isSelected) {
            final gateCoord = Board.coordinateAt(player.startOuterIndex);
            final gateCenter = DaayakattaiBoardGeometry.cellCenter(
                boardRect, gateCoord.x, gateCoord.y);
            final Paint gateTargetPaint = Paint()
              ..color = const Color(0xFFFFD700).withOpacity(0.4 + 0.3 * pulse)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3.0);
            canvas.drawCircle(
                gateCenter, cellW * (0.35 + 0.15 * pulse), gateTargetPaint);
          }

          _drawMarble(canvas, center, radius, marbleColor, isSelected,
              pulseValue: pulse);
        }
      }
    }

    // Draw stacked pieces with fractional offset separation
    piecesByCell.forEach((baseCenter, entries) {
      for (int i = 0; i < entries.length; i++) {
        final key = entries[i].key;
        final piece = entries[i].value;
        final double stackOffset =
            (i - (entries.length - 1) / 2.0) * cellW * 0.22;
        final Offset pieceCenter =
            baseCenter + Offset(stackOffset, stackOffset);

        final double radius = cellW * 0.32;
        final Color marbleColor = _teamColor(piece.owner.teamId);
        final bool isSelected = validPieceKeys.contains(key);

        _drawMarble(canvas, pieceCenter, radius, marbleColor, isSelected,
            pulseValue: pulse);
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
    // Elegant radiant gold halo for movable pieces
    if (selected) {
      final Paint auraPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFD700).withValues(alpha: 0.5 + 0.3 * pulseValue),
            const Color(0xFFFFE082).withValues(alpha: 0.15 * pulseValue),
            Colors.transparent,
          ],
          stops: const [0.0, 0.7, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: r * 1.8));
      canvas.drawCircle(center, r * 1.8, auraPaint);

      final Paint ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = Color.lerp(
            const Color(0xFFFFD700), const Color(0xFFFFF9C4), pulseValue)!;
      canvas.drawCircle(center, r * (1.25 + 0.15 * pulseValue), ringPaint);
    }

    // Contact drop shadow (skipped if piece is airborne with detached shadow)
    if (!skipDefaultShadow) {
      final Paint shadowPaint = Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.2);
      canvas.drawCircle(center + Offset(r * 0.1, r * 0.15), r, shadowPaint);
    }

    // 3D polished gemstone marble with rich radial gradient
    final Paint marblePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.35, -0.35),
        radius: 1.05,
        colors: [
          Color.lerp(marbleColor, Colors.white, 0.3)!,
          marbleColor,
          Color.lerp(marbleColor, Colors.black, 0.45)!,
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: r));
    canvas.drawCircle(center, r, marblePaint);

    // Inner rim glow for glass/lacquer translucency
    final Paint rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.1
      ..shader = RadialGradient(
        colors: [Colors.transparent, Colors.white.withValues(alpha: 0.35)],
        stops: const [0.75, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: r));
    canvas.drawCircle(center, r * 0.94, rimPaint);

    // Primary specular highlight (top-left)
    final Paint highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.fill;
    canvas.drawOval(
      Rect.fromCenter(
        center: center - Offset(r * 0.32, r * 0.32),
        width: r * 0.5,
        height: r * 0.3,
      ),
      highlightPaint,
    );

    // Secondary subtle bounce light (bottom-right)
    final Paint bouncePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..style = PaintingStyle.fill;
    canvas.drawOval(
      Rect.fromCenter(
        center: center + Offset(r * 0.25, r * 0.25),
        width: r * 0.35,
        height: r * 0.18,
      ),
      bouncePaint,
    );
  }

  @override
  bool shouldRepaint(covariant DaayakattaiBoardPainter oldDelegate) {
    return pulse != oldDelegate.pulse ||
        moveProgress != oldDelegate.moveProgress ||
        movingPieceKey != oldDelegate.movingPieceKey ||
        moveWaypoints != oldDelegate.moveWaypoints ||
        validPieceKeys.length != oldDelegate.validPieceKeys.length ||
        destinationHighlight != oldDelegate.destinationHighlight;
  }
}

class DaayakattaiBoard extends StatefulWidget {
  final GameMode? initialMode;
  final List<PlayerProfile>? initialProfiles;
  final int coinsPerPlayer;
  final List<int> npcPlayerIndices;
  final int npcDifficulty;
  final math.Random? random;

  const DaayakattaiBoard({
    super.key,
    this.initialMode,
    this.initialProfiles,
    this.coinsPerPlayer = 4,
    this.npcPlayerIndices = const [],
    this.npcDifficulty = 1,
    this.random,
  });

  @override
  State<DaayakattaiBoard> createState() => _DaayakattaiBoardState();
}

class _DaayakattaiBoardState extends State<DaayakattaiBoard>
    with TickerProviderStateMixin {
  final GlobalKey _boardKey = GlobalKey();

  late final AnimationController _pulseController;
  late final AnimationController _moveController;
  late final CurvedAnimation _moveAnimation;
  late final AnimationController _turnGlowController;
  late final AnimationController _victoryController;

  late DaayakattaiGame _game;
  final Stopwatch _matchClock = Stopwatch()..start();
  final Map<int, int> _rollCounts = {};
  final Map<int, int> _dhayamCounts = {};
  final Map<int, int> _twelveCounts = {};
  final Map<int, int> _cutCounts = {};
  GameMode _currentMode = GameMode.fourPlayerTeams;
  Set<String> _validPieceKeys = <String>{}; // formatted as "playerId-pieceId"
  String? _movingPieceKey;
  BoardCoordinate? _activeFromCell;
  List<BoardCoordinate> _activeMoveWaypoints = [];
  int? _selectedRollValue;
  bool _isDiceRolling = false;
  int _lastRollValue = 0;
  int _die1 = 0;
  int _die2 = 0;
  Move? _pendingMove;
  Language _selectedLanguage = Language.tamil;
  final DaayakattaiAudioService _audio = DaayakattaiAudioService();
  bool _passingTurn = false;
  Timer? _unusableRollTimer;
  bool _showVictoryOverlay = false;
  BoardCoordinate? _destinationHighlight;
  bool _showHelpOverlay = false;
  bool _npcActing = false;
  int? _pendingRollValue;
  Timer? _npcWatchdog;

  @override
  void initState() {
    super.initState();
    _currentMode = widget.initialMode ?? GameMode.fourPlayerTeams;
    _game = DaayakattaiGame(
        mode: _currentMode,
        coinsPerPlayer: widget.coinsPerPlayer,
        random: widget.random);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );

    _moveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );

    _moveAnimation = CurvedAnimation(
      parent: _moveController,
      curve: Curves.easeInOut,
    );

    _turnGlowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _victoryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _moveController.addStatusListener(_handleMoveStatus);

    // Init audio service and restore saved language preference
    _audio.init();
    DaayakattaiStorageService.getLanguage().then((lang) {
      final language = lang == 'english' ? Language.english : Language.tamil;
      DaayakattaiAudioService.setLanguage(language);
      if (mounted) setState(() => _selectedLanguage = language);
    });

    // If the first player is NPC, kick off their turn
    WidgetsBinding.instance.addPostFrameCallback((_) => _scheduleNpcAction());
  }

  bool _isCurrentPlayerNpc() {
    return widget.npcPlayerIndices.contains(_game.currentPlayerIndex);
  }

  NpcDifficulty get _npcDifficulty {
    switch (widget.npcDifficulty) {
      case 0:
        return NpcDifficulty.easy;
      case 2:
        return NpcDifficulty.hard;
      default:
        return NpcDifficulty.medium;
    }
  }

  void _scheduleNpcAction() {
    if (!mounted || _game.isGameOver || !_isCurrentPlayerNpc() || _npcActing)
      return;
    _npcActing = true;

    _npcWatchdog?.cancel();
    _npcWatchdog = Timer(const Duration(seconds: 4), () {
      if (!mounted) return;
      _npcActing = false;
      if (_isCurrentPlayerNpc() && !_game.isGameOver) {
        _scheduleNpcAction();
      }
    });

    Future.delayed(const Duration(milliseconds: 650), () {
      if (!mounted || _game.isGameOver || !_isCurrentPlayerNpc()) {
        _npcActing = false;
        _npcWatchdog?.cancel();
        return;
      }

      if (_game.needsRoll && !_isDiceRolling) {
        _rollDice(fromNpc: true);
      } else if (_game.hasPendingRolls && !_moveController.isAnimating) {
        final move = NpcPlayerService.selectMove(_game, _npcDifficulty);
        if (move != null) {
          final piece = _game.currentPlayer.pieces[move.pieceId];
          _executeMove(move, piece);
        } else {
          _npcActing = false;
          _npcWatchdog?.cancel();
          _advanceUnusableRoll();
        }
      } else {
        _npcActing = false;
        _npcWatchdog?.cancel();
      }
    });
  }

  void _resetGame(GameMode mode) {
    _unusableRollTimer?.cancel();
    setState(() {
      _currentMode = mode;
      _matchClock..reset()..start();
      _rollCounts.clear();
      _dhayamCounts.clear();
      _twelveCounts.clear();
      _cutCounts.clear();
      _game =
          DaayakattaiGame(mode: mode, coinsPerPlayer: widget.coinsPerPlayer);
      _validPieceKeys.clear();
      _movingPieceKey = null;
      _activeFromCell = null;
      _activeMoveWaypoints = [];
      _selectedRollValue = null;
      _isDiceRolling = false;
      _lastRollValue = 0;
      _die1 = 0;
      _die2 = 0;
      _pendingMove = null;
      _passingTurn = false;
      _showVictoryOverlay = false;
      _showHelpOverlay = false;
      _destinationHighlight = null;
      _npcActing = false;
      _pulseController.stop();
      _pulseController.value = 0;
      _victoryController.reset();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _scheduleNpcAction());
  }

  String _modeLabel(GameMode mode) {
    switch (mode) {
      case GameMode.twoPlayer:
        return '2 Players';
      case GameMode.threePlayer:
        return '3 Players';
      case GameMode.fourPlayer:
        return '4 Players';
      case GameMode.fourPlayerTeams:
        return '4 Players (2v2)';
      case GameMode.sixPlayerTeams:
        return '6 Players (3v2)';
      case GameMode.eightPlayerTeams:
        return '8 Players (4v2)';
      case GameMode.twelvePlayerTeams:
        return '12 Players (4v3)';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            return _buildGameTable(context, constraints);
          },
        ),
        if (_showVictoryOverlay) Positioned.fill(child: _buildVictoryOverlay()),
        if (_showHelpOverlay)
          Positioned.fill(
            child: GameHelpOverlay(
              onDismiss: () => setState(() => _showHelpOverlay = false),
            ),
          ),
      ],
    );
  }

  Widget _buildGameTable(BuildContext context, BoxConstraints constraints) {
    final landscape = constraints.maxWidth >= 960 ||
        (constraints.maxWidth >= 680 &&
            constraints.maxHeight < constraints.maxWidth);
    final boardSize = math.min(
        820.0,
        math.min(constraints.maxWidth - 24,
            math.max(220.0, constraints.maxHeight - 300)));
    final board = Center(
        child: SizedBox.square(
      dimension: landscape
          ? math
              .min(constraints.maxHeight - 112, constraints.maxWidth - 304)
              .clamp(180.0, 820.0)
          : boardSize,
      child: _buildBoardCanvas(),
    ));
    return DecoratedBox(
      decoration: const BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF193B31), Color(0xFF0C211C)])),
      child: SafeArea(
          child: Column(children: [
        _buildTableToolbar(),
        Expanded(
            child: landscape
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                        Expanded(
                            child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: board)),
                        SizedBox(
                            width: 272,
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.fromLTRB(8, 16, 24, 24),
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _buildNextAction(),
                                    const SizedBox(height: 16),
                                    _buildTableDice(),
                                    if (_game.pendingRolls.isNotEmpty) ...[
                                      const SizedBox(height: 16),
                                      _buildAvailableMoves(),
                                    ],
                                  ]),
                            )),
                      ])
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildNextAction(),
                          const SizedBox(height: 16),
                          board,
                          const SizedBox(height: 16),
                          if (_game.pendingRolls.isNotEmpty) ...[
                            _buildAvailableMoves(),
                            const SizedBox(height: 12),
                          ],
                          _buildTableDice(compact: true),
                          const SizedBox(height: 16),
                        ]),
                  )),
      ])),
    );
  }

  Widget _buildTableToolbar() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xFF345247)))),
        child: Row(children: [
          IconButton(
              tooltip: 'வெளியேறு / Leave game',
              constraints: const BoxConstraints(minWidth: 64, minHeight: 64),
              onPressed: () => _confirmExit(context),
              icon: const Icon(Icons.arrow_back_rounded, color: _goldInlay)),
          const Expanded(
              child: Text('தாயக்கட்டை',
                  style: TextStyle(fontSize: 22, color: Color(0xFFF5EEDD)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis)),
          IconButton(
              tooltip: 'விதிகள் / How to play',
              constraints: const BoxConstraints(minWidth: 64, minHeight: 64),
              onPressed: () => setState(() => _showHelpOverlay = true),
              icon: const Icon(Icons.help_outline_rounded, color: _goldInlay)),
          PopupMenuButton<String>(
            tooltip: 'மேலும் / More options',
            constraints: const BoxConstraints(minWidth: 220),
            icon: const SizedBox(
                width: 40,
                height: 40,
                child: Icon(Icons.more_horiz, color: _goldInlay)),
            onSelected: (value) async {
              if (value == 'scenario' && kDebugMode) {
                _showScenarioTester();
              } else if (value == 'language') {
                final next = _selectedLanguage == Language.tamil
                    ? Language.english
                    : Language.tamil;
                await DaayakattaiAudioService.setLanguage(next);
                await DaayakattaiStorageService.saveLanguage(
                    next == Language.tamil ? 'tamil' : 'english');
                if (mounted) setState(() => _selectedLanguage = next);
              } else if (value == 'restart') {
                final restart = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                          title: const Text('புதிய ஆட்டம் / New game?'),
                          content: const Text(
                              'This will end the current game and return all pieces home.'),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('தொடர் / Keep playing')),
                            FilledButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('புதிய ஆட்டம் / Restart')),
                          ],
                        ));
                if (restart == true && mounted) _resetGame(_currentMode);
              }
            },
            itemBuilder: (_) => [
              if (kDebugMode)
                const PopupMenuItem(
                    value: 'scenario',
                    height: 64,
                    child: Text('Scenario tester (debug)')),
              PopupMenuItem(
                  value: 'language',
                  height: 64,
                  child: Text(
                      _selectedLanguage == Language.tamil
                          ? 'Voice: English'
                          : 'குரல்: தமிழ்',
                      style: const TextStyle(fontSize: 18))),
              const PopupMenuItem(
                  value: 'restart',
                  height: 64,
                  child: Text('புதிய ஆட்டம் / Restart',
                      style: TextStyle(fontSize: 18))),
            ],
          ),
        ]),
      );

  Widget _buildNextAction() {
    final action = _game.isGameOver
        ? 'ஆட்டம் முடிந்தது / Game complete'
        : _isCurrentPlayerNpc()
            ? 'கணினி விளையாடுகிறது / Computer is playing'
            : _isDiceRolling
                ? 'தாயம் உருள்கிறது / Rolling the sticks…'
                : _moveController.isAnimating
                    ? 'காய் நகர்கிறது / Moving your piece…'
                    : _game.needsRoll
                        ? _game.extraRollGranted
                            ? 'வெட்டு! மீண்டும் எறியுங்கள் / Opponent cut! Roll again'
                            : 'தாயம் எறியுங்கள் / Roll the sticks'
                        : _passingTurn
                            ? 'நகர்த்த முடியாது. அடுத்த வீரரின் முறை. / No legal move. Next player shortly.'
                            : 'ஒளிரும் காயைத் தொடுங்கள் / Tap a highlighted piece';
    final name = _playerDisplayName(_game.currentPlayer.id);
    return Semantics(
      liveRegion: true,
      label: '$name. $action',
      child: Container(
        key: const ValueKey('current-turn-banner'),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: const Color(0xFF294A38),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _goldInlay, width: 1.5)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('▶ $name — உங்கள் முறை / YOUR TURN',
              style: const TextStyle(
                  fontSize: 18,
                  height: 1.35,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFFFDC87))),
          const SizedBox(height: 6),
          Text(action,
              style: const TextStyle(
                  fontSize: 18, height: 1.4, color: Color(0xFFF5EEDD))),
        ]),
      ),
    );
  }

  Widget _buildTableDice({bool compact = false}) {
    final canRoll = _game.needsRoll &&
        !_isDiceRolling &&
        !_moveController.isAnimating &&
        !_isCurrentPlayerNpc() &&
        !_game.isGameOver;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: const Color(0xFF17382E),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF365449))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (compact)
          Row(children: [
            Expanded(
                child: SizedBox(
                    height: 80,
                    child: DiceAnimationWidget(
                      width: double.infinity,
                      height: 80,
                      rollValue: _lastRollValue,
                      die1: _die1,
                      die2: _die2,
                      isRolling: _isDiceRolling,
                      canRoll: canRoll,
                      showPrompt: false,
                      onTap: _rollDice,
                      onAnimationComplete: _handleDiceAnimationComplete,
                    ))),
            const SizedBox(width: 12),
            SizedBox(width: 80, child: _buildRollResult(compact: true)),
          ])
        else ...[
          SizedBox(
              height: 88,
              child: DiceAnimationWidget(
                width: double.infinity,
                height: 88,
                rollValue: _lastRollValue,
                die1: _die1,
                die2: _die2,
                isRolling: _isDiceRolling,
                canRoll: canRoll,
                showPrompt: false,
                onTap: _rollDice,
                onAnimationComplete: _handleDiceAnimationComplete,
              )),
          const SizedBox(height: 12),
          _buildRollResult(),
          const SizedBox(height: 16),
        ],
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const ValueKey('roll-button'),
          style: FilledButton.styleFrom(
              minimumSize: const Size(64, 64),
              backgroundColor: _goldInlay,
              foregroundColor: const Color(0xFF102A23),
              disabledBackgroundColor: const Color(0xFF304A3E),
              disabledForegroundColor: const Color(0xFFB8C7BE),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16))),
          onPressed: canRoll ? _rollDice : null,
          icon: const Icon(Icons.casino_outlined),
          label: Text(
              _isDiceRolling
                  ? 'உருள்கிறது / Rolling…'
                  : 'தாயம் எறி / Roll sticks',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center),
        ),
      ]),
    );
  }

  Widget _buildRollResult({bool compact = false}) {
    final rolling = _isDiceRolling;
    final hasResult = _lastRollValue > 0 && !rolling;
    final bonus = hasResult && [1, 5, 6, 12].contains(_lastRollValue);
    final label = rolling
        ? 'தாயம் உருள்கிறது / Rolling the sticks'
        : !hasResult
            ? 'தாயம் எறியுங்கள் / Roll to begin'
            : bonus && _game.needsRoll && _game.pendingRolls.isNotEmpty
                ? 'மீண்டும் எறியுங்கள் / Roll again'
                : 'கடைசி தாயம் / Last roll';
    return Semantics(
        liveRegion: true,
        child: Container(
          key: const ValueKey('roll-result'),
          padding: EdgeInsets.all(compact ? 8 : 12),
          decoration: BoxDecoration(
              color: const Color(0xFF24483B),
              borderRadius: BorderRadius.circular(16)),
          child: compact
              ? Text(
                  rolling
                      ? '…'
                      : hasResult
                          ? '$_lastRollValue'
                          : '—',
                  key: const ValueKey('roll-value'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFD8BB83)))
              : Row(children: [
                  SizedBox(
                      width: 64,
                      child: Text(
                          rolling
                              ? '…'
                              : hasResult
                                  ? '$_lastRollValue'
                                  : '—',
                          key: const ValueKey('roll-value'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFD8BB83)))),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Text(label,
                          style: const TextStyle(
                              fontSize: 18,
                              height: 1.4,
                              color: Color(0xFFF5EEDD)))),
                ]),
        ));
  }

  Widget _buildAvailableMoves() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('உங்கள் தாயங்கள் / Your rolls',
              style: TextStyle(fontSize: 16, color: Color(0xFFB8C7BE))),
          const SizedBox(height: 8),
          Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _game.pendingRolls.map((roll) {
                final enabled = !_game.needsRoll &&
                    !_isDiceRolling &&
                    !_moveController.isAnimating &&
                    !_isCurrentPlayerNpc() &&
                    _game
                        .getLegalMoves(specificRollValue: roll.value)
                        .isNotEmpty;
                final selected = roll.value == _selectedRollValue;
                return Semantics(
                    selected: selected,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size(64, 64),
                          backgroundColor:
                              selected ? _goldInlay : const Color(0xFF214238),
                          foregroundColor: selected
                              ? const Color(0xFF102A23)
                              : const Color(0xFFF5EEDD),
                          side: BorderSide(
                              color: selected
                                  ? _goldInlay
                                  : const Color(0xFF52705B)),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14))),
                      onPressed: enabled
                          ? () => setState(() {
                                _selectedRollValue = roll.value;
                                _updateHighlights();
                              })
                          : null,
                      child: Text('${roll.value}',
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.bold)),
                    ));
              }).toList()),
        ],
      );

  Widget _buildBoardCanvas() {
    return LayoutBuilder(builder: (context, constraints) {
      final rect = DaayakattaiBoardGeometry.boardRect(
          Size(constraints.maxWidth, constraints.maxHeight));
      final cell = rect.width / 15;
      return Stack(children: [
        Positioned.fill(
            child: GestureDetector(
          onTapUp: _handleTapUp,
          excludeFromSemantics: true,
          child: AnimatedBuilder(
            animation: Listenable.merge([_pulseController, _moveAnimation]),
            builder: (context, _) => RepaintBoundary(
              key: _boardKey,
              child: CustomPaint(
                  painter: DaayakattaiBoardPainter(
                    game: _game,
                    validPieceKeys: Set.unmodifiable(_validPieceKeys),
                    pulse: _pulseController.value,
                    movingPieceKey: _movingPieceKey,
                    moveFromCell: _activeFromCell,
                    moveWaypoints: _activeMoveWaypoints,
                    moveProgress: _moveAnimation.value,
                    destinationHighlight: _destinationHighlight,
                  ),
                  size: Size.infinite),
            ),
          ),
        )),
        ..._buildPieceActions(rect, cell),
        for (int arm = 0; arm < 4; arm++)
          if (_game.players.any((p) => p.armIndex % 4 == arm))
            Positioned(
              left: rect.left + (arm == 0 || arm == 3 ? .25 : 10.25) * cell,
              top: rect.top + (arm < 2 ? 4.35 : 9.15) * cell,
              width: 4.5 * cell,
              height: math.min(1.55 * cell, 52),
              child: _buildHomeName(arm, cell),
            ),
      ]);
    });
  }

  // Identified controls sit over the painted coins. Both ordinary pointer
  // taps and assistive activation select the same piece without translating
  // a browser semantics event back into board coordinates.
  Iterable<Widget> _buildPieceActions(Rect rect, double cell) sync* {
    final player = _game.currentPlayer;
    for (final piece in player.pieces) {
      if (!_validPieceKeys.contains('${player.id}-${piece.id}')) continue;
      Offset center;
      var width = cell * 1.05;
      if (piece.state == PieceState.home) {
        center = DaayakattaiBoardGeometry.homePieceOffset(rect, player.armIndex, piece.id);
      } else {
        final coord = piece.coordinate!;
        center = DaayakattaiBoardGeometry.cellCenter(rect, coord.x, coord.y);
        final stack = player.pieces.where((p) => p.coordinate == coord).toList();
        final offset = (stack.indexOf(piece) - (stack.length - 1) / 2) * cell * .22;
        center += Offset(offset, offset);
        if (stack.length > 1) width = cell * .21;
      }
      void activate() => _handleAccessiblePieceTap(player.id, piece.id);
      yield Positioned(
        key: ValueKey('piece-action-${player.id}-${piece.id}'),
        left: center.dx - width / 2,
        top: center.dy - cell * .525,
        width: width,
        height: cell * 1.05,
        child: Semantics(
          container: true,
          label: 'Player ${player.id + 1}, காய் / piece ${piece.id + 1}. நகர்த்து / Move',
          button: true,
          enabled: true,
          onTap: activate,
          child: GestureDetector(
            excludeFromSemantics: true,
            behavior: HitTestBehavior.opaque,
            onTap: activate,
            child: const SizedBox.expand(),
          ),
        ),
      );
    }
  }

  Widget _buildHomeName(int arm, double cell) {
    final members = _game.players.where((p) => p.armIndex % 4 == arm).toList();
    final active = _game.currentPlayer.armIndex % 4 == arm;
    final player = active ? _game.currentPlayer : members.first;
    final names = members.map((p) => _playerDisplayName(p.id)).join(' • ');
    final displayName = _playerDisplayName(player.id).split('(').first.trim();
    final font = (cell * .58).clamp(14.0, 18.0);
    final scaledFont = MediaQuery.textScalerOf(context).scale(font);
    final lines =
        (math.min(cell * 1.55, 52) / (scaledFont * 1.05)).floor().clamp(1, 2);
    return Semantics(
      container: true,
      label: '$names. ${active ? "Current turn." : ""} ${const [
        'Red',
        'Blue',
        'Green',
        'Purple'
      ][player.teamId % 4]} home.',
      child: IgnorePointer(
          child: Container(
        key: ValueKey('home-name-$arm'),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: active ? _goldInlay : const Color(0xFF17382E),
          boxShadow: active
              ? [
                  BoxShadow(
                      color: _goldInlay.withValues(alpha: .4),
                      blurRadius: 14,
                      spreadRadius: 2)
                ]
              : null,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: active ? _goldInlay : _teamColor(player.teamId),
              width: active ? 3 : 1),
        ),
        child: Text(
            members.length > 1
                ? '$displayName +${members.length - 1}'
                : displayName,
            textAlign: TextAlign.center,
            maxLines: lines,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: font,
                height: 1.05,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                color: active
                    ? const Color(0xFF102A23)
                    : const Color(0xFFF5EEDD))),
      )),
    );
  }

  void _confirmExit(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF21483C),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: _goldInlay, width: 1.5),
        ),
        title: const Text(
          'ஆட்டத்தை விட்டு வெளியேறவா?\nLeave Match?',
          style: TextStyle(
              color: _goldInlay, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'தற்போதைய ஆட்டம் சேமிக்கப்படாது.\nCurrent game progress will be lost.',
          style: TextStyle(color: Colors.white70, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('தொடர் / Continue',
                style: TextStyle(color: Colors.white70, fontSize: 15)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.maybePop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _goldInlay,
              foregroundColor: const Color(0xFF102A23),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('வெளியேறு / Leave',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _advanceUnusableRoll() {
    if (!mounted ||
        _isDiceRolling ||
        _moveController.isAnimating ||
        _game.isGameOver ||
        !_game.hasPendingRolls ||
        _game.needsRoll ||
        _game.getLegalMoves().isNotEmpty) return;
    _unusableRollTimer?.cancel();
    final previousPlayer = _game.currentPlayerIndex;
    setState(() {
      _passingTurn = false;
      while (_game.currentPlayerIndex == previousPlayer &&
          _game.hasPendingRolls &&
          !_game.needsRoll &&
          _game.getLegalMoves().isEmpty) {
        _game.skipCurrentRoll();
      }
      _selectedRollValue =
          _game.hasPendingRolls ? _game.pendingRolls.first.value : null;
    });
    if (_game.currentPlayerIndex != previousPlayer) {
      _audio.speakTurn(_playerDisplayName(_game.currentPlayer.id));
    }
    _updateHighlights();
    _npcActing = false;
    _npcWatchdog?.cancel();
    _scheduleNpcAction();
  }

  void _handleDiceAnimationComplete() {
    setState(() {
      _isDiceRolling = false;
    });

    if (_game.currentRoll != null) {
      _audio.speakRoll(_lastRollValue);
    }

    _npcActing = false;
    _npcWatchdog?.cancel();
    _updateHighlights();
    _scheduleNpcAction();
  }

  @override
  void dispose() {
    _unusableRollTimer?.cancel();
    _npcWatchdog?.cancel();
    _pulseController.dispose();
    _moveAnimation.dispose();
    _moveController.dispose();
    _turnGlowController.dispose();
    _victoryController.dispose();
    super.dispose();
  }

  String _playerDisplayName(int playerIndex) {
    if (widget.initialProfiles != null &&
        playerIndex < widget.initialProfiles!.length) {
      final profile = widget.initialProfiles![playerIndex];
      if (profile.name.isNotEmpty) return profile.name;
    }
    return 'Player ${playerIndex + 1}';
  }

  String _playerAvatar(int playerIndex) {
    if (widget.initialProfiles != null &&
        playerIndex < widget.initialProfiles!.length) {
      final avatar = widget.initialProfiles![playerIndex].avatarKey;
      if (avatar.isNotEmpty) return avatar;
    }
    return 'P${playerIndex + 1}';
  }

  Widget _buildVictoryOverlay() {
    final winningTeamId = _game.winningTeamId ?? 0;
    final winnerColor = _teamColor(winningTeamId);
    final rankings = _game.finishedRankings;

    return AnimatedBuilder(
      animation: _victoryController,
      builder: (context, _) {
        final double t = _victoryController.value;
        final double scale = 0.5 + 0.5 * Curves.elasticOut.transform(t);
        final double opacity = Curves.easeIn.transform(t.clamp(0.0, 1.0));

        return Container(
          color: Colors.black.withOpacity(0.82 * opacity),
          child: Center(
            child: Opacity(
              opacity: opacity,
              child: Transform.scale(
                scale: scale,
                child: Container(
                  width: 340,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
                  decoration: BoxDecoration(
                    color: const Color(0xFF102A23),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: _goldInlay, width: 2.5),
                    boxShadow: [
                      BoxShadow(
                        color: winnerColor.withOpacity(0.4),
                        blurRadius: 40,
                        spreadRadius: 8,
                      ),
                      BoxShadow(
                        color: _goldInlay.withOpacity(0.3),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Trophy icon with glow
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: winnerColor.withOpacity(0.2),
                          border: Border.all(color: _goldInlay, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: winnerColor.withOpacity(
                                  0.5 + 0.3 * math.sin(t * math.pi * 2)),
                              blurRadius: 16 + 8 * math.sin(t * math.pi * 2),
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: const Center(
                          child: Text(
                            '\u{1F3C6}',
                            style: TextStyle(fontSize: 36),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      // Victory text
                      Text(
                        '\u{0BB5}\u{0BC6}\u{0BB1}\u{0BCD}\u{0BB1}\u{0BBF}!', // வெற்றி!
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: _goldInlay,
                          shadows: [
                            Shadow(
                                color: winnerColor.withOpacity(0.6),
                                blurRadius: 12),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      // Winning team name with color
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 6),
                        decoration: BoxDecoration(
                          color: winnerColor.withOpacity(0.25),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: winnerColor, width: 1.5),
                          boxShadow: [
                            BoxShadow(
                              color: winnerColor.withOpacity(0.3),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: Text(
                          DaayakattaiTeam.values[winningTeamId % 4].label,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: winnerColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      // Rankings
                      if (rankings.isNotEmpty) ...[
                        const Text(
                          'Rankings',
                          style: TextStyle(
                            color: Color(0xFFD8BB83),
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...List.generate(math.min(rankings.length, 3), (i) {
                          final playerId = rankings[i];
                          final medalIcons = [
                            '\u{1F947}',
                            '\u{1F948}',
                            '\u{1F949}'
                          ]; // gold/silver/bronze
                          final pColor =
                              _teamColor(_game.players[playerId].teamId);
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              children: [
                                Text(medalIcons[i],
                                    style: const TextStyle(fontSize: 20)),
                                const SizedBox(width: 8),
                                Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: pColor,
                                    border:
                                        Border.all(color: _goldInlay, width: 1),
                                  ),
                                  child: Center(
                                    child: Text(
                                      _playerAvatar(playerId),
                                      style: const TextStyle(
                                          fontSize: 10, color: Colors.white),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _playerDisplayName(playerId),
                                    style: TextStyle(
                                      color:
                                          i == 0 ? _goldInlay : Colors.white70,
                                      fontWeight: i == 0
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                      fontSize: 14,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                        const SizedBox(height: 14),
                      ],
                      // Action buttons
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _goldInlay,
                            foregroundColor: const Color(0xFF102A23),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () {
                            setState(() {
                              _showVictoryOverlay = false;
                              _victoryController.reset();
                            });
                            _resetGame(_currentMode);
                          },
                          child: const Text(
                            'Play Again',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _goldInlay,
                                side: BorderSide(
                                    color: _goldInlay.withOpacity(0.5)),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () {
                                setState(() {
                                  _showVictoryOverlay = false;
                                  _victoryController.reset();
                                });
                                Navigator.pop(context);
                              },
                              child: const Text('Menu',
                                  style: TextStyle(fontSize: 13)),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _goldInlay,
                                side: BorderSide(
                                    color: _goldInlay.withOpacity(0.5)),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.share, size: 16),
                              label: const Text('Share',
                                  style: TextStyle(fontSize: 13)),
                              onPressed: () {
                                DaayakattaiShareService.shareMatchResult(
                                  winnerTeamId: winningTeamId,
                                  gameMode: _modeLabel(_currentMode),
                                  language: _selectedLanguage == Language.tamil
                                      ? 'tamil'
                                      : 'english',
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _handleGameFinished() async {
    final playerStats = <String, PlayerMatchStats>{};

    for (int i = 0; i < _game.players.length; i++) {
      String profileId = 'fallback-$i';
      if (widget.initialProfiles != null &&
          i < widget.initialProfiles!.length) {
        profileId = widget.initialProfiles![i].id;
      }
      playerStats[profileId] = PlayerMatchStats(
        teamId: _game.players[i].teamId,
        rollsCount: _rollCounts[i] ?? 0,
        dhavamsRolled: _dhayamCounts[i] ?? 0,
        pannirendusRolled: _twelveCounts[i] ?? 0,
        piecesCut: _cutCounts[i] ?? 0,
        piecesFinished: _game.players[i].pieces
            .where((p) => p.state == PieceState.finished)
            .length,
      );
    }

    _matchClock.stop();
    final record = MatchRecord(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      timestamp: DateTime.now(),
      durationSeconds: _matchClock.elapsed.inSeconds,
      gameMode: _modeLabel(_currentMode),
      winnerTeamId: _game.winningTeamId ?? 0,
      statsPerPlayer: playerStats,
    );

    // Show the result immediately; saving history must not hold up victory.
    if (mounted) {
      setState(() {
        _showVictoryOverlay = true;
      });
      _victoryController.forward(from: 0);
    }
    await DaayakattaiStorageService.logMatch(record);
  }

  void _handleMoveStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    if (_pendingMove == null) return;

    setState(() {
      final rollToConsume = _pendingRollValue ??
          ((_pendingMove!.rollValue > 0)
              ? _pendingMove!.rollValue
              : _selectedRollValue);
      final movingPlayer = _pendingMove!.playerId;
      final result =
          _game.applyMove(_pendingMove!, consumedRollValue: rollToConsume);
      _cutCounts.update(movingPlayer, (count) => count + result.cutPieces.length,
          ifAbsent: () => result.cutPieces.length);
      _movingPieceKey = null;
      _activeFromCell = null;
      _activeMoveWaypoints = [];
      _pendingMove = null;
      _pendingRollValue = null;
      _destinationHighlight = null;
      _validPieceKeys.clear();
      _pulseController.stop();
      _pulseController.value = 0;

      // Play tactile wooden marble tap sound on landing
      _audio.playMarbleTapSound();

      // Audio feedback after move
      if (result.cutPieces.isNotEmpty) {
        _audio.speakCut();
      } else if (_game.isGameOver) {
        _audio.speakVictory(_game.winningTeamId ?? 0);
      }

      if (_game.isGameOver) {
        _handleGameFinished();
      } else {
        if (result.turnEnded) {
          _selectedRollValue = null;
          _audio.speakTurn(_playerDisplayName(_game.currentPlayer.id));
        } else {
          if (_game.hasPendingRolls) {
            _selectedRollValue = _game.pendingRolls.first.value;
          }
        }
        _updateHighlights();
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _npcActing = false;
      _npcWatchdog?.cancel();
      _scheduleNpcAction();
    });
  }

  void _rollDice({bool fromNpc = false}) {
    if (_moveController.isAnimating || !_game.needsRoll || _isDiceRolling)
      return;
    if (!fromNpc && _isCurrentPlayerNpc()) return;

    // Play authentic South Indian metallic brass dice clatter immediately
    _audio.playDiceRollSound();

    setState(() {
      _isDiceRolling = true;
      final playerId = _game.currentPlayerIndex;
      final roll = _game.rollDice();
      _rollCounts.update(playerId, (count) => count + 1, ifAbsent: () => 1);
      if (roll.value == 1) {
        _dhayamCounts.update(playerId, (count) => count + 1, ifAbsent: () => 1);
      }
      if (roll.value == 12) {
        _twelveCounts.update(playerId, (count) => count + 1, ifAbsent: () => 1);
      }
      _lastRollValue = roll.value;
      _die1 = roll.die1;
      _die2 = roll.die2;
    });
  }

  void _updateHighlights() {
    if (!mounted) return;
    _unusableRollTimer?.cancel();

    setState(() {
      if (_game.needsRoll || _isDiceRolling || _moveController.isAnimating) {
        _validPieceKeys.clear();
        _passingTurn = false;
        _pulseController.stop();
        _pulseController.value = 0;
        return;
      }
      // Auto-select first pending roll if none selected
      if (_selectedRollValue == null && _game.hasPendingRolls) {
        _selectedRollValue = _game.pendingRolls.first.value;
      }

      // Clear selection if roll is no longer in pending bank
      if (_selectedRollValue != null &&
          !_game.pendingRolls.any((r) => r.value == _selectedRollValue)) {
        _selectedRollValue =
            _game.hasPendingRolls ? _game.pendingRolls.first.value : null;
      }

      // If currently selected roll has no legal moves, check if another pending roll has legal moves
      if (_game.hasPendingRolls) {
        final currentMoves =
            _game.getLegalMoves(specificRollValue: _selectedRollValue);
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

      final legalMoves =
          _game.getLegalMoves(specificRollValue: _selectedRollValue);
      if (legalMoves.isNotEmpty) {
        _passingTurn = false;
        _validPieceKeys = legalMoves
            .map((m) => '${_game.currentPlayerIndex}-${m.pieceId}')
            .toSet();
        if (!_pulseController.isAnimating) {
          _pulseController.repeat(reverse: true);
        }
      } else {
        _validPieceKeys.clear();
        _pulseController.stop();
        _pulseController.value = 0;

        // An unusable bank advances automatically; this is not a player choice.
        if (_game.hasPendingRolls &&
            !_game.needsRoll &&
            !_isCurrentPlayerNpc()) {
          _passingTurn = true;
          final expectedPlayer = _game.currentPlayerIndex;
          _unusableRollTimer = Timer(const Duration(milliseconds: 1600), () {
            if (mounted &&
                _passingTurn &&
                _game.currentPlayerIndex == expectedPlayer) {
              _advanceUnusableRoll();
            }
          });
        }
      }
    });
  }

  void _handleAccessiblePieceTap(int playerId, int pieceId) {
    if (_isCurrentPlayerNpc() || _isDiceRolling || _game.needsRoll ||
        _moveController.isAnimating || _movingPieceKey != null ||
        _game.currentPlayer.id != playerId) return;
    final moves = _game.getLegalMoves(specificRollValue: _selectedRollValue)
        .where((move) => move.pieceId == pieceId);
    if (moves.isEmpty) return;
    _executeMove(moves.first, _game.currentPlayer.pieces[pieceId]);
  }

  void _handleTapUp(TapUpDetails details) {
    if (_isCurrentPlayerNpc()) return;
    if (_isDiceRolling ||
        _game.needsRoll ||
        !_game.hasPendingRolls ||
        _moveController.isAnimating ||
        _movingPieceKey != null) {
      return;
    }

    final RenderBox? box =
        _boardKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;

    final Offset local = box.globalToLocal(details.globalPosition);
    final Rect rect = DaayakattaiBoardGeometry.boardRect(box.size);
    if (!rect.contains(local)) return;

    final double cellW = rect.width / _gridSize;
    final double cellH = rect.height / _gridSize;

    final int row =
        ((local.dy - rect.top) ~/ cellH).clamp(0, _gridSize - 1).toInt();
    final int col =
        ((local.dx - rect.left) ~/ cellW).clamp(0, _gridSize - 1).toInt();

    final player = _game.currentPlayer;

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
        final bool inPlayerQuadrant =
            (player.armIndex == 0 && row <= 5 && col <= 5) ||
                (player.armIndex == 1 && row <= 5 && col >= 9) ||
                (player.armIndex == 2 && row >= 9 && col >= 9) ||
                (player.armIndex == 3 && row >= 9 && col <= 5);

        final Offset homeOffset = DaayakattaiBoardGeometry.homePieceOffset(
            rect, player.armIndex, piece.id);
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
          final Offset baseCenter =
              DaayakattaiBoardGeometry.cellCenter(rect, coord.x, coord.y);

          final cellPieces =
              player.pieces.where((p) => p.coordinate == coord).toList();
          final int pieceIdx = cellPieces.indexOf(piece);
          final double stackOffset =
              (pieceIdx - (cellPieces.length - 1) / 2.0) * cellW * 0.22;
          final Offset visualCenter =
              baseCenter + Offset(stackOffset, stackOffset);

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
    }

    if (bestMove != null && bestPiece != null) {
      _executeMove(bestMove, bestPiece);
    }
  }

  void _executeMove(Move move, Piece piece) {
    final rollUsed = move.rollValue > 0
        ? move.rollValue
        : (_selectedRollValue ??
            (_game.hasPendingRolls ? _game.pendingRolls.first.value : 1));

    final waypoints = _game.getMovePath(move, piece, rollUsed);

    // Show destination highlight briefly before animating
    BoardCoordinate? destCoord;
    if (waypoints.isNotEmpty) {
      final last = waypoints.last;
      if (last.x >= 0 && last.y >= 0) {
        destCoord = last;
      }
    }

    setState(() {
      _destinationHighlight = destCoord;
      _activeFromCell = piece.state == PieceState.home
          ? const BoardCoordinate(-1, -1)
          : piece.coordinate;
      _activeMoveWaypoints = waypoints;
      _pendingMove = move;
      _pendingRollValue = rollUsed;
      _selectedRollValue = rollUsed;
      _movingPieceKey = '${_game.currentPlayerIndex}-${piece.id}';
      _validPieceKeys.clear();
      _pulseController.stop();
      _pulseController.value = 0;
    });

    // Brief delay to show destination marker, then start move animation
    Future.delayed(const Duration(milliseconds: 200), () {
      if (!mounted) return;
      final hopCount = math.max(1, waypoints.length);
      _moveController.duration =
          Duration(milliseconds: math.max(300, 160 * hopCount));
      _moveController.forward(from: 0);
    });
  }

  // ==================== SCENARIO TESTER METHODS ====================

  void _showScenarioTester() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF102A23),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Color(0xFFD8BB83), width: 2),
        ),
        title: const Text(
          'Scenario Tester',
          style:
              TextStyle(color: Color(0xFFF1E4C4), fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildScenarioButton(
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
              label: '🎲 Force Roll 5 (வைகல்)',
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
              icon: Icons.block,
              label: 'Jodu Block (Pairs Blocking)',
              onTap: _scenarioJoduBlock,
            ),
            _buildScenarioButton(
              icon: Icons.lock,
              label: 'Vettu Lock (Entry Blocked)',
              onTap: _scenarioVettuLock,
            ),
            _buildScenarioButton(
              icon: Icons.lock_open,
              label: 'Vettu Unlock (Inner Access)',
              onTap: _scenarioVettuUnlock,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child:
                const Text('Close', style: TextStyle(color: Color(0xFFD8BB83))),
          ),
        ],
      ),
    );
  }

  Widget _buildScenarioButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: InkWell(
        onTap: () {
          Navigator.pop(context);
          onTap();
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF581616),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFD8BB83), width: 1),
          ),
          child: Row(
            children: [
              Icon(icon, color: const Color(0xFFD8BB83)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFFF1E4C4),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _scenarioJoduBlock() {
    setState(() {
      _currentMode = GameMode.fourPlayerTeams;
      _game = DaayakattaiGame(mode: _currentMode);
      // Place Player 0 pieces 0 and 1 at outer index 5 (Jodu pair)
      _game.debugSetupPiece(0, 0, PieceState.outer, outerSteps: 5);
      _game.debugSetupPiece(0, 1, PieceState.outer, outerSteps: 5);
      // Place Player 1 piece 0 at outer index 3 (behind the pair)
      _game.debugSetupPiece(1, 0, PieceState.outer, outerSteps: 3);
      // Set Player 1's turn with a queued roll of 2
      _game.debugAddPendingRoll(2);
      _game.debugSetupGameState(currentPlayerIndex: 1, rollingPhase: false);
      _updateHighlights();
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'Scenario: Player 2 tries to land on Player 1\'s pair (blocked!)')),
      );
    }
  }

  void _scenarioVettuLock() {
    setState(() {
      _currentMode = GameMode.twoPlayer;
      _game = DaayakattaiGame(mode: _currentMode);
      // Place Player 0 piece 0 at the inner track gate (outerLength = 24)
      _game.debugSetupPiece(0, 0, PieceState.outer,
          outerSteps: Board.outerLength);
      // hasVettu defaults to false on new game
      _game.debugAddPendingRoll(3);
      _game.debugSetupGameState(currentPlayerIndex: 0, rollingPhase: false);
      _updateHighlights();
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'Scenario: Enter inner track without a capture (blocked!)')),
      );
    }
  }

  void _scenarioVettuUnlock() {
    setState(() {
      _currentMode = GameMode.twoPlayer;
      _game = DaayakattaiGame(mode: _currentMode);
      // Place Player 0 piece 0 at the inner track gate
      _game.debugSetupPiece(0, 0, PieceState.outer,
          outerSteps: Board.outerLength);
      // Grant hasVettu so entry to inner track is allowed
      _game.players[0].hasVettu = true;
      _game.debugAddPendingRoll(3);
      _game.debugSetupGameState(currentPlayerIndex: 0, rollingPhase: false);
      _updateHighlights();
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Scenario: Enter inner track after a capture (Allowed!)')),
      );
    }
  }
}
