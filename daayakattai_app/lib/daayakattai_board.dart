import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kDebugMode, setEquals;
import 'package:flutter/services.dart' show HapticFeedback;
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
    final double minDim = math.min(size.width, size.height);
    final double margin = (minDim * 0.012).clamp(4.0, 12.0);
    final double side = minDim - margin * 2;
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
  final ui.Picture? cachedBoardPicture;
  final Size? cachedBoardSize;
  final int activePlayerIndex;
  final int activeArm;
  final String pieceSnapshot;
  final BoardCoordinate? lastMoveFrom;
  final BoardCoordinate? lastMoveTo;
  final Set<BoardCoordinate> legalDestinations;
  final Set<BoardCoordinate> captureDestinations;
  final BoardCoordinate? impactCoord;
  final bool impactIsCapture;
  final double impactProgress;
  final String? badgeFontFamily;

  DaayakattaiBoardPainter({
    required this.game,
    required this.validPieceKeys,
    required this.pulse,
    this.movingPieceKey,
    this.moveFromCell,
    this.moveWaypoints,
    this.moveProgress = 0.0,
    this.destinationHighlight,
    this.cachedBoardPicture,
    this.cachedBoardSize,
    this.lastMoveFrom,
    this.lastMoveTo,
    this.legalDestinations = const {},
    this.captureDestinations = const {},
    this.impactCoord,
    this.impactIsCapture = false,
    this.impactProgress = 0.0,
    this.badgeFontFamily,
  })  : activePlayerIndex = game.currentPlayerIndex,
        activeArm = game.currentPlayer.armIndex % 4,
        pieceSnapshot = _computePieceSnapshot(game);

  static String _computePieceSnapshot(DaayakattaiGame game) {
    final buf = StringBuffer();
    for (final p in game.players) {
      buf
        ..write(p.id)
        ..write(p.hasVettu ? 'V:' : ':');
      for (final c in p.pieces) {
        buf
          ..write(c.state.index)
          ..write(',')
          ..write(c.pathStep)
          ..write(';');
      }
    }
    return buf.toString();
  }

  /// Renders the static wood frame, felt surface, cells, safe lotus tiles,
  /// inner-lane tints, outer direction chevrons, center sanctuary, and
  /// recessed home pockets. Cached into a [ui.Picture] by the board widget.
  static void drawStaticBoard(Canvas canvas, Size size, int coinsPerPlayer) {
    final Rect boardRect = DaayakattaiBoardGeometry.boardRect(size);
    if (boardRect == Rect.zero) return;
    final double cellW = boardRect.width / _gridSize;
    final double cellH = boardRect.height / _gridSize;

    _drawTableSurfaceStatic(canvas, boardRect, cellW);
    _drawHomePocketsStatic(canvas, boardRect, cellW, cellH, coinsPerPlayer);
    _drawGridCellsStatic(canvas, boardRect, cellW, cellH);
    _drawDirectionChevronsStatic(canvas, boardRect, cellW, cellH);
    _drawCenterHomeSquareStatic(canvas, boardRect, cellW, cellH);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final Rect boardRect = DaayakattaiBoardGeometry.boardRect(size);
    if (boardRect == Rect.zero) return;
    final double cellW = boardRect.width / _gridSize;
    final double cellH = boardRect.height / _gridSize;

    if (cachedBoardPicture != null && cachedBoardSize == size) {
      canvas.drawPicture(cachedBoardPicture!);
    } else {
      drawStaticBoard(canvas, size, game.coinsPerPlayer);
    }

    _drawActivePlayerYard(canvas, boardRect, cellW, cellH);
    _drawLastMoveGlaze(canvas, boardRect, cellW, cellH);
    _drawPieces(canvas, boardRect, cellW, cellH);
    _drawSanctuaryFinishedPips(canvas, boardRect, cellW, cellH);
    _drawLegalDestinations(canvas, boardRect, cellW, cellH);
    _drawDestinationHighlight(canvas, boardRect, cellW, cellH);
    _drawImpactRipple(canvas, boardRect, cellW, cellH);
  }

  void _drawLastMoveGlaze(
      Canvas canvas, Rect boardRect, double cellW, double cellH) {
    final glazeFill = Paint()
      ..color = const Color(0xFFFFCA45).withValues(alpha: 0.24);
    final glazeRim = Paint()
      ..color = const Color(0xFFFFDF7A).withValues(alpha: 0.62)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    for (final coord in [lastMoveFrom, lastMoveTo]) {
      if (coord == null ||
          coord.x < 0 ||
          coord.y < 0 ||
          coord.x >= _gridSize ||
          coord.y >= _gridSize) {
        continue;
      }
      if (coord.x >= 6 && coord.x <= 8 && coord.y >= 6 && coord.y <= 8) {
        continue;
      }
      final cellRect = Rect.fromLTWH(
        boardRect.left + coord.y * cellW,
        boardRect.top + coord.x * cellH,
        cellW,
        cellH,
      ).deflate(0.8);
      canvas.drawRect(cellRect, glazeFill);
      canvas.drawRect(cellRect.deflate(0.6), glazeRim);
    }
  }

  void _drawLegalDestinations(
      Canvas canvas, Rect boardRect, double cellW, double cellH) {
    if (legalDestinations.isEmpty) return;
    for (final coord in legalDestinations) {
      if (coord.x < 0 ||
          coord.y < 0 ||
          coord.x >= _gridSize ||
          coord.y >= _gridSize) {
        continue;
      }
      final center = DaayakattaiBoardGeometry.cellCenter(
          boardRect, coord.x, coord.y);
      if (captureDestinations.contains(coord)) {
        // Chess/Lichess-inspired pulsing capture ring around vulnerable opponent piece
        final ringR = cellW * (0.41 + 0.04 * pulse);
        canvas.drawCircle(
          center,
          ringR,
          Paint()
            ..color = const Color(0xFFFF5A5F).withValues(alpha: 0.35 + 0.25 * pulse)
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(4.0, cellW * 0.14)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
        );
        canvas.drawCircle(
          center,
          ringR,
          Paint()
            ..color = const Color(0xFFFF5A5F).withValues(alpha: 0.92)
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(2.2, cellW * 0.085),
        );
        canvas.drawCircle(
          center,
          ringR - math.max(1.2, cellW * 0.04),
          Paint()
            ..color = const Color(0xFFFFE599).withValues(alpha: 0.78)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.9,
        );
      } else {
        // Chess.com-inspired calm legal destination dot
        final dotR = math.max(3.5, cellW * 0.16);
        canvas.drawCircle(
          center,
          dotR,
          Paint()..color = const Color(0xFF1A4334).withValues(alpha: 0.44),
        );
        canvas.drawCircle(
          center,
          dotR,
          Paint()
            ..color = const Color(0xFFFFE5A0).withValues(alpha: 0.78)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0,
        );
      }
    }
  }

  void _drawSanctuaryFinishedPips(
      Canvas canvas, Rect boardRect, double cellW, double cellH) {
    final centerRect = Rect.fromLTWH(
      boardRect.left + 6 * cellW,
      boardRect.top + 6 * cellH,
      3 * cellW,
      3 * cellH,
    );
    final cx = centerRect.center.dx;
    final cy = centerRect.center.dy;
    final pipR = math.max(2.8, cellW * 0.14);

    for (int arm = 0; arm < 4; arm++) {
      final finished = game.players
          .where((p) => p.armIndex % 4 == arm)
          .expand((p) => p.pieces)
          .where((c) => c.state == PieceState.finished)
          .toList();
      if (finished.isEmpty) continue;

      final count = finished.length;
      final spacing = pipR * 2.35;
      final dist = cellW * 1.16;
      for (int i = 0; i < count; i++) {
        final colOffset = (i % 3 - (math.min(count, 3) - 1) / 2.0) * spacing;
        final rowLayer = i ~/ 3;
        final radial = dist - rowLayer * pipR * 2.15;
        final Offset pos;
        switch (arm) {
          case 0: // North
            pos = Offset(cx + colOffset, cy - radial);
            break;
          case 1: // East
            pos = Offset(cx + radial, cy + colOffset);
            break;
          case 2: // South
            pos = Offset(cx + colOffset, cy + radial);
            break;
          default: // West
            pos = Offset(cx - radial, cy + colOffset);
            break;
        }
        final color = _teamColor(finished[i].owner.teamId);
        canvas.drawCircle(
          pos + const Offset(0, 1.0),
          pipR,
          Paint()..color = Colors.black.withValues(alpha: 0.35),
        );
        canvas.drawCircle(
          pos,
          pipR,
          Paint()..color = const Color(0xFFF6DF99),
        );
        canvas.drawCircle(
          pos,
          pipR * 0.72,
          Paint()..color = color,
        );
      }
    }
  }

  void _drawImpactRipple(
      Canvas canvas, Rect boardRect, double cellW, double cellH) {
    if (impactCoord == null || impactProgress <= 0.0 || impactProgress >= 1.0) {
      return;
    }
    final center = DaayakattaiBoardGeometry.cellCenter(
        boardRect, impactCoord!.x, impactCoord!.y);
    final eased = 1.0 - math.pow(1.0 - impactProgress, 3).toDouble();
    final fade = (1.0 - impactProgress).clamp(0.0, 1.0);
    final maxR = impactIsCapture ? cellW * 1.35 : cellW * 0.85;
    final radius = cellW * 0.25 + maxR * eased;
    final color = impactIsCapture
        ? const Color(0xFFFF6B6B)
        : const Color(0xFFFFE596);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = color.withValues(alpha: 0.72 * fade)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (impactIsCapture ? 3.8 : 2.2) * fade,
    );
    if (impactIsCapture) {
      canvas.drawCircle(
        center,
        radius * 0.68,
        Paint()
          ..color = const Color(0xFFFFE082).withValues(alpha: 0.55 * fade)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0 * fade,
      );
    }
  }

  void _drawDestinationHighlight(
      Canvas canvas, Rect boardRect, double cellW, double cellH) {
    if (destinationHighlight == null) return;
    final center = DaayakattaiBoardGeometry.cellCenter(
      boardRect,
      destinationHighlight!.x,
      destinationHighlight!.y,
    );
    final double size = cellW * 0.34;

    final Path diamond = Path()
      ..moveTo(center.dx, center.dy - size)
      ..lineTo(center.dx + size, center.dy)
      ..lineTo(center.dx, center.dy + size)
      ..lineTo(center.dx - size, center.dy)
      ..close();

    final Paint glowPaint = Paint()
      ..color = const Color(0xFFFFD700).withValues(alpha: 0.45 + 0.3 * pulse)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4.0 + 2.0 * pulse);
    canvas.drawPath(diamond, glowPaint);

    final Paint fillPaint = Paint()
      ..color = const Color(0xFFFFDC73).withValues(alpha: 0.9);
    canvas.drawPath(diamond, fillPaint);

    final Paint borderPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawPath(diamond, borderPaint);
  }

  static void _drawTableSurfaceStatic(
      Canvas canvas, Rect boardRect, double cellW) {
    final outerRadius = Radius.circular(cellW * .65);
    final frameRect = boardRect.inflate(cellW * .16);
    final frame = RRect.fromRectAndRadius(frameRect, outerRadius);

    // Subtle grounded board shadow
    canvas.drawRRect(
      frame.shift(Offset(0, cellW * .12)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.45)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, cellW * .25),
    );

    // Carved rosewood/teak outer bezel
    canvas.drawRRect(
      frame,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF52321E), Color(0xFF2B190E), Color(0xFF422616)],
        ).createShader(frameRect),
    );

    // Subtle carved wood-grain lines inside the bezel border
    final grainLight = Paint()
      ..color = const Color(0xFF8C5B38).withValues(alpha: 0.22)
      ..strokeWidth = 0.8;
    final grainDark = Paint()
      ..color = const Color(0xFF1A0E07).withValues(alpha: 0.25)
      ..strokeWidth = 0.8;
    for (int i = 0; i < 6; i++) {
      final frac = (i + 0.5) / 6.0;
      final gy = frameRect.top + frameRect.height * frac;
      canvas.drawLine(Offset(frameRect.left + cellW * .18, gy),
          Offset(frameRect.right - cellW * .18, gy), i.isEven ? grainLight : grainDark);
    }

    // Thin inlaid brass rim
    canvas.drawRRect(
      frame.deflate(cellW * .04),
      Paint()
        ..color = const Color(0xFFD9B468).withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, cellW * .035),
    );

    // Small brass corner rivets/clasps
    final rivetPaint = Paint()..color = const Color(0xFFE7C77E);
    final rivetOffset = cellW * .22;
    final rivetR = math.max(1.8, cellW * .055);
    for (final pt in [
      Offset(frameRect.left + rivetOffset, frameRect.top + rivetOffset),
      Offset(frameRect.right - rivetOffset, frameRect.top + rivetOffset),
      Offset(frameRect.left + rivetOffset, frameRect.bottom - rivetOffset),
      Offset(frameRect.right - rivetOffset, frameRect.bottom - rivetOffset),
    ]) {
      canvas.drawCircle(pt, rivetR, rivetPaint);
    }

    // Deep emerald felt playing surface
    final surface =
        RRect.fromRectAndRadius(boardRect, Radius.circular(cellW * .48));
    canvas.drawRRect(
      surface,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment.center,
          radius: 0.9,
          colors: [Color(0xFF235243), Color(0xFF173A2F), Color(0xFF102A22)],
        ).createShader(boardRect),
    );

    // Inner muted gold hairline frame
    canvas.drawRRect(
      surface.deflate(cellW * .1),
      Paint()
        ..color = const Color(0xFFD8BB83).withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  static Path _cornerYardPath(
      Rect boardRect, double cellW, double cellH, int arm) {
    final right = arm == 1 || arm == 2;
    final bottom = arm == 2 || arm == 3;
    Offset pt(double gx, double gy) {
      final x = right ? _gridSize - gx : gx;
      final y = bottom ? _gridSize - gy : gy;
      return Offset(boardRect.left + x * cellW, boardRect.top + y * cellH);
    }

    // L-shaped yard hugging coins + nameplate while cleanly notching out the junction cell (5,5)
    final p0 = pt(0.22, 0.22);
    final p1 = pt(5.82, 0.22);
    final p2 = pt(5.82, 4.86);
    final p3 = pt(4.86, 4.86);
    final p4 = pt(4.86, 5.82);
    final p5 = pt(0.22, 5.82);

    return _roundedPolygon([p0, p1, p2, p3, p4, p5], cellW * 0.34,
        notchIndex: 3, notchRadius: cellW * 0.22);
  }

  static Path _roundedPolygon(List<Offset> pts, double radius,
      {int? notchIndex, double? notchRadius}) {
    final path = Path();
    final n = pts.length;
    for (int i = 0; i < n; i++) {
      final prev = pts[(i - 1 + n) % n];
      final curr = pts[i];
      final next = pts[(i + 1) % n];
      final r = (i == notchIndex && notchRadius != null) ? notchRadius : radius;
      final v1 = prev - curr;
      final v2 = next - curr;
      final d1 = v1.distance;
      final d2 = v2.distance;
      final clamped = math.min(r, math.min(d1, d2) * 0.45);
      final start = curr + v1 / d1 * clamped;
      final end = curr + v2 / d2 * clamped;
      if (i == 0) {
        path.moveTo(start.dx, start.dy);
      } else {
        path.lineTo(start.dx, start.dy);
      }
      path.quadraticBezierTo(curr.dx, curr.dy, end.dx, end.dy);
    }
    return path..close();
  }

  static void _drawHomePocketsStatic(Canvas canvas, Rect boardRect,
      double cellW, double cellH, int coinsPerPlayer) {
    for (int arm = 0; arm < 4; arm++) {
      final colour = DaayakattaiBoardGeometry.teamColor(arm);
      final trayPath = _cornerYardPath(boardRect, cellW, cellH, arm);
      canvas.drawPath(
        trayPath,
        Paint()..color = const Color(0xFF0E251E).withValues(alpha: 0.55),
      );
      canvas.drawPath(
        trayPath,
        Paint()
          ..color = colour.withValues(alpha: 0.38)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );

      for (int piece = 0; piece < coinsPerPlayer; piece++) {
        final center =
            DaayakattaiBoardGeometry.homePieceOffset(boardRect, arm, piece);
        canvas.drawCircle(
          center,
          cellW * .46,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(0.25, 0.25),
              colors: [Color(0xFF1A3E32), Color(0xFF0D211B)],
            ).createShader(Rect.fromCircle(center: center, radius: cellW * .46)),
        );
        canvas.drawCircle(
          center,
          cellW * .46,
          Paint()
            ..color = const Color(0xFF51705E)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0,
        );
      }
    }
  }

  void _drawActivePlayerYard(
      Canvas canvas, Rect boardRect, double cellW, double cellH) {
    final activeColour = _teamColor(game.currentPlayer.teamId);
    final trayPath = _cornerYardPath(boardRect, cellW, cellH, activeArm);

    // Soft outer gold aura
    canvas.drawPath(
      trayPath,
      Paint()
        ..color = _goldInlay.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(5.0, cellW * .16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0),
    );
    // Team-tinted yard fill
    canvas.drawPath(
        trayPath, Paint()..color = activeColour.withValues(alpha: .22));
    // Crisp gold double border
    canvas.drawPath(
        trayPath,
        Paint()
          ..color = const Color(0xFFFFDE8A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(2.6, cellW * .075));

    // Highlight active player's pocket rings
    for (int piece = 0; piece < game.coinsPerPlayer; piece++) {
      final center =
          DaayakattaiBoardGeometry.homePieceOffset(boardRect, activeArm, piece);
      canvas.drawCircle(
        center,
        cellW * .46,
        Paint()
          ..color = _goldInlay.withValues(alpha: 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }
  }

  static void _drawGridCellsStatic(
      Canvas canvas, Rect boardRect, double cellW, double cellH) {
    for (int row = 0; row < _gridSize; row++) {
      for (int col = 0; col < _gridSize; col++) {
        if (DaayakattaiBoardGeometry.isUnusedCorner(row, col)) continue;
        if (row >= 6 && row <= 8 && col >= 6 && col <= 8) continue;

        final Rect cellRect = Rect.fromLTWH(
          boardRect.left + col * cellW,
          boardRect.top + row * cellH,
          cellW,
          cellH,
        ).deflate(0.5);

        final Paint cellPaint = Paint();
        final Paint borderPaint = Paint()
          ..color = const Color(0xFF4A3623).withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9;

        if (DaayakattaiBoardGeometry.isSafeCrossCell(row, col)) {
          if (row == 5 && col == 5) {
            _drawDualSafeCell(canvas, cellRect, _safePurple, _safeRed, borderPaint);
            continue;
          } else if (row == 5 && col == 9) {
            _drawDualSafeCell(canvas, cellRect, _safeBlue, _safeRed, borderPaint);
            continue;
          } else if (row == 9 && col == 5) {
            _drawDualSafeCell(canvas, cellRect, _safePurple, _safeGreen, borderPaint);
            continue;
          } else if (row == 9 && col == 9) {
            _drawDualSafeCell(canvas, cellRect, _safeBlue, _safeGreen, borderPaint);
            continue;
          }

          Color safeColor;
          if ((row == 0 && col == 7) || (row == 5 && col == 7)) {
            safeColor = _safeRed;
          } else if ((row == 7 && col == 0) || (row == 7 && col == 5)) {
            safeColor = _safePurple;
          } else if ((row == 7 && col == 9) || (row == 7 && col == 14)) {
            safeColor = _safeBlue;
          } else if ((row == 14 && col == 7) || (row == 9 && col == 7)) {
            safeColor = _safeGreen;
          } else {
            safeColor = _cellMapleLight;
          }

          cellPaint.shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(safeColor, Colors.white, 0.14)!,
              safeColor,
              Color.lerp(safeColor, Colors.black, 0.22)!,
            ],
          ).createShader(cellRect);
          canvas.drawRect(cellRect, cellPaint);
          _drawSafeLotusMotif(canvas, cellRect);
        } else {
          // Subtle jewel tint for each arm's central runway lane
          Color? laneTint;
          if (col == 7 && row >= 1 && row <= 4) {
            laneTint = _safeRed;
          } else if (row == 7 && col >= 10 && col <= 13) {
            laneTint = _safeBlue;
          } else if (col == 7 && row >= 10 && row <= 13) {
            laneTint = _safeGreen;
          } else if (row == 7 && col >= 1 && col <= 4) {
            laneTint = _safePurple;
          }

          // Chessboard-inspired alternating warm ivory & toasted sandalwood tiles
          final bool isDarkSquare = (row + col).isOdd;
          final Color baseLight =
              isDarkSquare ? const Color(0xFFEFE0BC) : const Color(0xFFF9EED7);
          final Color baseDark =
              isDarkSquare ? const Color(0xFFDFC89A) : const Color(0xFFEEDBB6);
          final light = laneTint == null
              ? baseLight
              : Color.lerp(baseLight, laneTint, isDarkSquare ? 0.26 : 0.20)!;
          final dark = laneTint == null
              ? baseDark
              : Color.lerp(baseDark, laneTint, isDarkSquare ? 0.32 : 0.26)!;
          cellPaint.shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [light, dark],
          ).createShader(cellRect);
          canvas.drawRect(cellRect, cellPaint);

          // Subtle bevel highlight inside top-left edges
          final bevel = Paint()
            ..color = Colors.white.withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.7;
          canvas.drawLine(cellRect.topLeft, cellRect.topRight, bevel);
          canvas.drawLine(cellRect.topLeft, cellRect.bottomLeft, bevel);

          if (laneTint != null) {
            // Subtle center diamond ornament along the inner runway
            final c = cellRect.center;
            final s = cellRect.width * 0.14;
            final d = Path()
              ..moveTo(c.dx, c.dy - s)
              ..lineTo(c.dx + s, c.dy)
              ..lineTo(c.dx, c.dy + s)
              ..lineTo(c.dx - s, c.dy)
              ..close();
            canvas.drawPath(d, Paint()..color = laneTint.withValues(alpha: 0.3));
          }
        }

        canvas.drawRect(cellRect, borderPaint);
      }
    }
  }

  static void _drawDualSafeCell(Canvas canvas, Rect cellRect, Color first,
      Color second, Paint borderPaint) {
    final p = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(first, Colors.white, 0.08)!,
          Color.lerp(second, Colors.black, 0.12)!,
        ],
      ).createShader(cellRect);
    canvas.drawRect(cellRect, p);
    _drawSafeLotusMotif(canvas, cellRect);
    canvas.drawRect(cellRect, borderPaint);
  }

  static void _drawSafeLotusMotif(Canvas canvas, Rect cellRect) {
    // Crisp gold diagonal filigree X
    final goldX = Paint()
      ..color = const Color(0xFFFFDF8E).withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.8, cellRect.width * 0.04);
    final inset = cellRect.deflate(cellRect.width * 0.1);
    canvas.drawLine(inset.topLeft, inset.bottomRight, goldX);
    canvas.drawLine(inset.topRight, inset.bottomLeft, goldX);

    // Inner kolam / lotus diamond star
    final c = cellRect.center;
    final r = cellRect.width * 0.24;
    final diamond = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + r, c.dy)
      ..lineTo(c.dx, c.dy + r)
      ..lineTo(c.dx - r, c.dy)
      ..close();
    canvas.drawPath(
      diamond,
      Paint()
        ..color = const Color(0xFFFFE5A0).withValues(alpha: 0.32)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(diamond, goldX);
    canvas.drawCircle(
      c,
      cellRect.width * 0.065,
      Paint()..color = const Color(0xFFFFE8A8),
    );
  }

  static void _drawDirectionChevronsStatic(
      Canvas canvas, Rect boardRect, double cellW, double cellH) {
    // Draw subtle clockwise directional chevrons at the midpoints of each outer arm edge
    final paint = Paint()
      ..color = const Color(0xFF4F3822).withValues(alpha: 0.38)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = math.max(1.1, cellW * 0.06);

    const sampleIndices = [2, 5, 11, 16, 19, 25, 30, 33, 39, 44, 47, 53];
    for (final idx in sampleIndices) {
      final a = Board.outerTrack[idx % Board.outerLength];
      final b = Board.outerTrack[(idx + 1) % Board.outerLength];
      final from = DaayakattaiBoardGeometry.cellCenter(boardRect, a.x, a.y);
      final to = DaayakattaiBoardGeometry.cellCenter(boardRect, b.x, b.y);
      final dir = to - from;
      final angle = math.atan2(dir.dy, dir.dx);
      final center = from;
      final size = cellW * 0.16;

      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angle);
      final chev = Path()
        ..moveTo(-size * 0.6, -size)
        ..lineTo(size * 0.6, 0)
        ..lineTo(-size * 0.6, size);
      canvas.drawPath(chev, paint);
      canvas.restore();
    }
  }

  static void _drawCenterHomeSquareStatic(
      Canvas canvas, Rect boardRect, double cellW, double cellH) {
    final rect = Rect.fromLTWH(boardRect.left + 6 * cellW,
            boardRect.top + 6 * cellH, 3 * cellW, 3 * cellH)
        .deflate(.5);
    // Warm champagne-gold sanctuary backdrop
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFFF6E7BE), Color(0xFFE3C88B), Color(0xFFCFA962)],
          stops: [0.0, 0.62, 1.0],
        ).createShader(rect),
    );
    // Four subtle directional team corner triangles hinting at the 4 sanctuary entrances
    final cx = rect.center.dx;
    final cy = rect.center.dy;
    const triAlpha = 0.22;
    void drawTri(Offset a, Offset b, Color c) {
      final path = Path()
        ..moveTo(cx, cy)
        ..lineTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy)
        ..close();
      canvas.drawPath(path, Paint()..color = c.withValues(alpha: triAlpha));
    }

    drawTri(rect.topLeft, rect.topRight, _safeRed);
    drawTri(rect.topRight, rect.bottomRight, _safeBlue);
    drawTri(rect.bottomRight, rect.bottomLeft, _safeGreen);
    drawTri(rect.bottomLeft, rect.topLeft, _safePurple);

    // Double inlaid border
    canvas.drawRect(
      rect,
      Paint()
        ..color = const Color(0xFF4A311F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawRect(
      rect.deflate(cellW * .12),
      Paint()
        ..color = const Color(0xFF9C7228).withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Layered 8-petal lotus mandala
    final petalFill = Paint()..color = const Color(0xFF1F4E3E).withValues(alpha: 0.16);
    final petalStroke = Paint()
      ..color = const Color(0xFF1E493A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, cellW * .042);
    for (int petal = 0; petal < 8; petal++) {
      final angle = petal * math.pi / 4;
      final center =
          rect.center + Offset(math.cos(angle), math.sin(angle)) * cellW * .42;
      canvas.drawCircle(center, cellW * .27, petalFill);
      canvas.drawCircle(center, cellW * .27, petalStroke);
    }
    canvas.drawCircle(
      rect.center,
      cellW * .26,
      Paint()..color = const Color(0xFF1D483A),
    );
    canvas.drawCircle(
      rect.center,
      cellW * .15,
      Paint()..color = const Color(0xFFF5D88A),
    );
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

            // Render brass-and-lacquer coin at airborne center
            final Color marbleColor = _teamColor(player.teamId);
            final bool isSelected = validPieceKeys.contains(key);
            _drawMarble(canvas, center, scaledR, marbleColor, isSelected,
                skipDefaultShadow: true, hasVettu: player.hasVettu);
            continue;
          }
        }

        if (piece.state == PieceState.outer ||
            piece.state == PieceState.inner) {
          piecesByCell.putIfAbsent(center, () => []).add(MapEntry(key, piece));
        } else {
          final double radius = cellW * 0.36;
          final Color marbleColor = _teamColor(player.teamId);
          final bool isSelected = validPieceKeys.contains(key);

          // If movable piece at home, also highlight destination gate cell on board
          if (isSelected) {
            final gateCoord = Board.coordinateAt(player.startOuterIndex);
            final gateCenter = DaayakattaiBoardGeometry.cellCenter(
                boardRect, gateCoord.x, gateCoord.y);
            final Paint gateTargetPaint = Paint()
              ..color = const Color(0xFFFFD700).withValues(alpha: 0.45 + 0.3 * pulse)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0);
            canvas.drawCircle(
                gateCenter, cellW * (0.35 + 0.14 * pulse), gateTargetPaint);
          }

          _drawMarble(canvas, center, radius, marbleColor, isSelected,
              pulseValue: pulse, hasVettu: player.hasVettu);
        }
      }
    }

    // Draw stacked pieces with fractional offset separation and Jodu badge
    piecesByCell.forEach((baseCenter, entries) {
      final stackCountByTeam = <int, int>{};
      for (final e in entries) {
        final tid = e.value.owner.teamId;
        stackCountByTeam[tid] = (stackCountByTeam[tid] ?? 0) + 1;
      }
      for (int i = 0; i < entries.length; i++) {
        final key = entries[i].key;
        final piece = entries[i].value;
        final double stackOffset =
            (i - (entries.length - 1) / 2.0) * cellW * 0.22;
        final Offset pieceCenter =
            baseCenter + Offset(stackOffset, stackOffset);

        final double radius = cellW * 0.33;
        final Color marbleColor = _teamColor(piece.owner.teamId);
        final bool isSelected = validPieceKeys.contains(key);
        final int sameTeamStack = stackCountByTeam[piece.owner.teamId] ?? 1;
        final bool isTopOfPair = sameTeamStack >= 2 && i == entries.length - 1;

        _drawMarble(
          canvas,
          pieceCenter,
          radius,
          marbleColor,
          isSelected,
          pulseValue: pulse,
          hasVettu: piece.owner.hasVettu,
          stackBadge: isTopOfPair ? sameTeamStack : 0,
        );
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
    bool hasVettu = false,
    int stackBadge = 0,
  }) {
    // Radiant gold halo for legal movable coins
    if (selected) {
      final Paint auraPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFD700).withValues(alpha: 0.55 + 0.3 * pulseValue),
            const Color(0xFFFFE082).withValues(alpha: 0.18 * pulseValue),
            Colors.transparent,
          ],
          stops: const [0.0, 0.68, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: r * 1.9));
      canvas.drawCircle(center, r * 1.9, auraPaint);

      final Paint ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = Color.lerp(
            const Color(0xFFFFD700), const Color(0xFFFFF9C4), pulseValue)!;
      canvas.drawCircle(center, r * (1.24 + 0.14 * pulseValue), ringPaint);
    }

    // Grounded elliptical contact shadow (shifted for isometric light)
    if (!skipDefaultShadow) {
      canvas.drawOval(
        Rect.fromCenter(
          center: center + Offset(r * 0.08, r * 0.28),
          width: r * 2.02,
          height: r * 1.58,
        ),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.46)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.24),
      );
    }

    // Raised cylindrical dark-bronze pedestal base (3D physical thickness)
    canvas.drawCircle(
      center + Offset(0, r * 0.15),
      r * 0.98,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF5E4112), Color(0xFFB88A38), Color(0xFF52370E)],
          stops: [0.0, 0.48, 1.0],
        ).createShader(
            Rect.fromCircle(center: center + Offset(0, r * 0.15), radius: r * 0.98)),
    );

    // Burnished 22k gold upper bezel ring
    canvas.drawCircle(
      center,
      r * 0.96,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF0B8), Color(0xFFD6AE5A), Color(0xFF936A1F)],
        ).createShader(Rect.fromCircle(center: center, radius: r * 0.96)),
    );

    // Jewel-toned enameled center dome
    final innerR = r * 0.78;
    canvas.drawCircle(
      center,
      innerR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.34, -0.36),
          radius: 1.08,
          colors: [
            Color.lerp(marbleColor, Colors.white, 0.42)!,
            marbleColor,
            Color.lerp(marbleColor, Colors.black, 0.50)!,
          ],
          stops: const [0.0, 0.50, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: innerR)),
    );

    // Delicate inner gold filament ring
    canvas.drawCircle(
      center,
      innerR * 0.9,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.7, r * 0.06)
        ..color = const Color(0xFFFFE7A3).withValues(alpha: 0.42),
    );

    // Primary specular highlight (top-left)
    canvas.drawOval(
      Rect.fromCenter(
        center: center - Offset(innerR * 0.32, innerR * 0.32),
        width: innerR * 0.52,
        height: innerR * 0.30,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );

    // Vettu unlocked emblem: crisp golden 4-point star
    if (hasVettu) {
      final sr = innerR * 0.42;
      final star = Path()
        ..moveTo(center.dx, center.dy - sr)
        ..lineTo(center.dx + sr * 0.34, center.dy - sr * 0.34)
        ..lineTo(center.dx + sr, center.dy)
        ..lineTo(center.dx + sr * 0.34, center.dy + sr * 0.34)
        ..lineTo(center.dx, center.dy + sr)
        ..lineTo(center.dx - sr * 0.34, center.dy + sr * 0.34)
        ..lineTo(center.dx - sr, center.dy)
        ..lineTo(center.dx - sr * 0.34, center.dy - sr * 0.34)
        ..close();
      canvas.drawPath(star, Paint()..color = const Color(0xFFFFE68B));
    }

    // Jodu stacked-pair count pill
    if (stackBadge >= 2) {
      final badgeCenter = center + Offset(r * 0.62, -r * 0.62);
      final badgeR = math.max(5.5, r * 0.46);
      canvas.drawCircle(
        badgeCenter,
        badgeR,
        Paint()..color = const Color(0xFF102A22),
      );
      canvas.drawCircle(
        badgeCenter,
        badgeR,
        Paint()
          ..color = const Color(0xFFFFDE8A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: '$stackBadge',
          style: TextStyle(
            fontFamily: badgeFontFamily,
            color: const Color(0xFFFFE599),
            fontSize: badgeR * 1.35,
            fontWeight: FontWeight.w800,
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, badgeCenter - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant DaayakattaiBoardPainter oldDelegate) {
    return activePlayerIndex != oldDelegate.activePlayerIndex ||
        activeArm != oldDelegate.activeArm ||
        pieceSnapshot != oldDelegate.pieceSnapshot ||
        !setEquals(validPieceKeys, oldDelegate.validPieceKeys) ||
        pulse != oldDelegate.pulse ||
        moveProgress != oldDelegate.moveProgress ||
        movingPieceKey != oldDelegate.movingPieceKey ||
        moveWaypoints != oldDelegate.moveWaypoints ||
        destinationHighlight != oldDelegate.destinationHighlight ||
        cachedBoardPicture != oldDelegate.cachedBoardPicture ||
        lastMoveFrom != oldDelegate.lastMoveFrom ||
        lastMoveTo != oldDelegate.lastMoveTo ||
        !setEquals(legalDestinations, oldDelegate.legalDestinations) ||
        !setEquals(captureDestinations, oldDelegate.captureDestinations) ||
        impactCoord != oldDelegate.impactCoord ||
        impactIsCapture != oldDelegate.impactIsCapture ||
        impactProgress != oldDelegate.impactProgress ||
        badgeFontFamily != oldDelegate.badgeFontFamily;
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
  late final AnimationController _impactController;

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
  String? _toastText;
  Color? _toastAccent;
  Timer? _toastTimer;
  ui.Picture? _staticBoardPicture;
  Size? _staticBoardSize;
  BoardCoordinate? _lastMoveFrom;
  BoardCoordinate? _lastMoveTo;
  Set<BoardCoordinate> _legalDestinations = const {};
  Set<BoardCoordinate> _captureDestinations = const {};
  BoardCoordinate? _impactCoord;
  bool _impactIsCapture = false;

  ui.Picture _ensureStaticBoardPicture(Size size) {
    if (_staticBoardPicture != null && _staticBoardSize == size) {
      return _staticBoardPicture!;
    }
    _staticBoardPicture?.dispose();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    DaayakattaiBoardPainter.drawStaticBoard(
        canvas, size, widget.coinsPerPlayer);
    _staticBoardPicture = recorder.endRecording();
    _staticBoardSize = size;
    return _staticBoardPicture!;
  }

  void _showToast(String message,
      {Color? accent, Duration duration = const Duration(milliseconds: 1600)}) {
    _toastTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _toastText = message;
      _toastAccent = accent;
    });
    _toastTimer = Timer(duration, () {
      if (mounted) setState(() => _toastText = null);
    });
  }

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

    _impactController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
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
    _toastTimer?.cancel();
    setState(() {
      _toastText = null;
      _toastAccent = null;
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
      _lastMoveFrom = null;
      _lastMoveTo = null;
      _legalDestinations = const {};
      _captureDestinations = const {};
      _impactCoord = null;
      _impactIsCapture = false;
      _impactController.stop();
      _impactController.value = 0;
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
    final liveAction = _currentLiveActionLabel();
    return Stack(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            return _buildGameTable(context, constraints);
          },
        ),
        Positioned(
          left: 0,
          top: 0,
          child: IgnorePointer(
            child: Semantics(
              liveRegion: true,
              container: true,
              label:
                  '${_playerDisplayName(_game.currentPlayer.id)}. $liveAction',
              child: const SizedBox(width: 1, height: 1),
            ),
          ),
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
    final hasBank = _game.pendingRolls.isNotEmpty;
    if (landscape) {
      final double sidePanelWidth = constraints.maxWidth >= 1200 ? 236.0 : 212.0;
      final double landscapeBoardSize = math.max(
        180.0,
        math.min(
          constraints.maxHeight - 8.0,
          constraints.maxWidth - sidePanelWidth - 16.0,
        ),
      );
      return DecoratedBox(
        decoration: const BoxDecoration(
            gradient: RadialGradient(
                center: Alignment(0, -0.2),
                radius: 1.15,
                colors: [Color(0xFF193D32), Color(0xFF0B1F1A)])),
        child: SafeArea(
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 4, 10, 4),
                  child: Center(
                    child: SizedBox.square(
                      dimension: landscapeBoardSize,
                      child: _buildBoardCanvas(),
                    ),
                  ),
                ),
                SizedBox(
                  width: sidePanelWidth,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(0, 6, 10, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildTableToolbar(embedded: true),
                        Expanded(
                          child: Center(
                            child: SingleChildScrollView(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment:
                                    CrossAxisAlignment.stretch,
                                children: [
                                  _buildTableDice(sidePanel: true),
                                  if (hasBank) ...[
                                    const SizedBox(height: 10),
                                    _buildAvailableMoves(),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final bool tallPortrait = constraints.maxHeight >= 760;
    final bool showBilingualCompactRoll = constraints.maxWidth >= 380;
    final double reservedHeight = hasBank
        ? (tallPortrait ? 196.0 : 188.0)
        : (tallPortrait ? 142.0 : 134.0);
    final double portraitBoardSize = math.max(
      220.0,
      math.min(
        constraints.maxWidth - 4.0,
        constraints.maxHeight - reservedHeight,
      ),
    );
    final board = Center(
        child: SizedBox.square(
      dimension: portraitBoardSize,
      child: _buildBoardCanvas(),
    ));
    return DecoratedBox(
      decoration: const BoxDecoration(
          gradient: RadialGradient(
              center: Alignment(0, -0.2),
              radius: 1.15,
              colors: [Color(0xFF193D32), Color(0xFF0B1F1A)])),
      child: SafeArea(
        child: Column(children: [
          _buildTableToolbar(),
          Expanded(
              child: LayoutBuilder(builder: (context, bodyConstraints) {
            final content = Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: board,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (hasBank) ...[
                          _buildAvailableMoves(),
                          const SizedBox(height: 6),
                        ],
                        _buildTableDice(
                          compact: true,
                          compactHeight: tallPortrait ? 64.0 : 58.0,
                          showBilingualCompactRoll: showBilingualCompactRoll,
                        ),
                      ],
                    ),
                  ),
                ]);
            final double minHeight = portraitBoardSize +
                (hasBank
                    ? (tallPortrait ? 148.0 : 140.0)
                    : (tallPortrait ? 94.0 : 86.0));
            if (bodyConstraints.maxHeight < minHeight) {
              return SingleChildScrollView(
                child: SizedBox(
                  height: minHeight,
                  child: content,
                ),
              );
            }
            return content;
          })),
        ]),
      ),
    );
  }

  String _currentLiveActionLabel() {
    if (_game.isGameOver) return 'ஆட்டம் முடிந்தது / Game complete';
    if (_isCurrentPlayerNpc()) {
      return 'கணினி விளையாடுகிறது / Computer is playing';
    }
    if (_isDiceRolling) return 'தாயம் உருள்கிறது / Rolling the sticks…';
    if (_moveController.isAnimating) {
      return 'காய் நகர்கிறது / Moving your piece…';
    }
    if (_game.needsRoll) {
      return _game.extraRollGranted
          ? 'வெட்டு! மீண்டும் எறியுங்கள் / Opponent cut! Roll again'
          : 'தாயம் எறியுங்கள் / Roll the sticks';
    }
    if (_passingTurn) {
      return 'நகர்த்த முடியாது. அடுத்த வீரரின் முறை. / No legal move. Next player shortly.';
    }
    return 'ஒளிரும் காயைத் தொடுங்கள் / Tap a highlighted piece';
  }

  Widget _buildTableToolbar({bool embedded = false}) => SizedBox(
        height: 46,
        child: Padding(
          padding: embedded
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 6),
          child: Row(children: [
            _toolbarIconPill(
              tooltip: 'வெளியேறு / Leave game',
              icon: Icons.arrow_back_rounded,
              onPressed: () => _confirmExit(context),
            ),
            const Spacer(),
            _toolbarIconPill(
              tooltip: 'விதிகள் / How to play',
              icon: Icons.help_outline_rounded,
              onPressed: () => setState(() => _showHelpOverlay = true),
            ),
            const SizedBox(width: 6),
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFF17382E).withValues(alpha: 0.72),
                shape: BoxShape.circle,
                border: Border.all(
                  color: _goldInlay.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: PopupMenuButton<String>(
                tooltip: 'மேலும் / More options',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 220),
                icon: const Icon(Icons.more_horiz, color: _goldInlay, size: 22),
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
            ),
          ]),
        ),
      );

  Widget _toolbarIconPill({
    required String tooltip,
    required IconData icon,
    required VoidCallback onPressed,
  }) =>
      Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: const Color(0xFF17382E).withValues(alpha: 0.72),
          shape: BoxShape.circle,
          border: Border.all(
            color: _goldInlay.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: IconButton(
          tooltip: tooltip,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          onPressed: onPressed,
          icon: Icon(icon, color: _goldInlay, size: 22),
        ),
      );

  Widget _buildFloatingToast() {
    final activeText = _passingTurn
        ? 'நகர்த்த முடியாது / No legal move'
        : _toastText;
    final accent = _passingTurn
        ? const Color(0xFFD8BB83)
        : (_toastAccent ?? _goldInlay);
    return IgnorePointer(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeIn,
        child: activeText == null
            ? const SizedBox.shrink()
            : Container(
                key: ValueKey('toast-$activeText'),
                margin: const EdgeInsets.symmetric(horizontal: 14),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF0E261F).withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: accent, width: 1.6),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.45),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Text(
                  activeText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFF7EBD3),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildTableDice({
    bool compact = false,
    bool sidePanel = false,
    double compactHeight = 60.0,
    bool showBilingualCompactRoll = false,
  }) {
    final canRoll = _game.needsRoll &&
        !_isDiceRolling &&
        !_moveController.isAnimating &&
        !_isCurrentPlayerNpc() &&
        !_game.isGameOver;
    final activeColor = _teamColor(_game.currentPlayer.teamId);

    final rollButton = FilledButton(
      key: const ValueKey('roll-button'),
      style: FilledButton.styleFrom(
        minimumSize: Size(
            compact ? (showBilingualCompactRoll ? 104 : 68) : 64,
            compact ? compactHeight : 54),
        backgroundColor: canRoll ? _goldInlay : const Color(0xFF2B463C),
        foregroundColor: const Color(0xFF102A23),
        disabledBackgroundColor: const Color(0xFF2B463C),
        disabledForegroundColor: const Color(0xFFAAB9B0),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onPressed: canRoll ? _rollDice : null,
      child: Semantics(
        label: 'தாயம் எறி / Roll sticks',
        excludeSemantics: true,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: compact && !showBilingualCompactRoll
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _isDiceRolling
                          ? Icons.autorenew_rounded
                          : Icons.casino_outlined,
                      size: 18,
                    ),
                    Text(
                      _isDiceRolling ? '…' : 'Roll',
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w800),
                    ),
                  ],
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _isDiceRolling
                          ? Icons.autorenew_rounded
                          : Icons.casino_outlined,
                      size: 20,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _isDiceRolling ? '…' : 'எறி / Roll',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
        ),
      ),
    );

    return Container(
      padding: EdgeInsets.all(compact ? 8 : 10),
      decoration: BoxDecoration(
        color: const Color(0xFF132E25).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: canRoll
              ? activeColor.withValues(alpha: 0.85)
              : const Color(0xFF345247),
          width: canRoll ? 1.8 : 1.0,
        ),
        boxShadow: canRoll
            ? [
                BoxShadow(
                  color: activeColor.withValues(alpha: 0.25),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: compact
          ? Row(children: [
              Expanded(
                child: SizedBox(
                  height: compactHeight,
                  child: DiceAnimationWidget(
                    width: double.infinity,
                    height: compactHeight,
                    rollValue: _lastRollValue,
                    die1: _die1,
                    die2: _die2,
                    isRolling: _isDiceRolling,
                    canRoll: canRoll,
                    accentColor: activeColor,
                    showPrompt: false,
                    onTap: _rollDice,
                    onAnimationComplete: _handleDiceAnimationComplete,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                  width: 52,
                  height: compactHeight,
                  child: _buildRollResult(compact: true)),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: showBilingualCompactRoll ? 104 : 68,
                  maxWidth: showBilingualCompactRoll ? 128 : 80,
                ),
                child: rollButton,
              ),
            ])
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: sidePanel ? 68 : 74,
                  child: DiceAnimationWidget(
                    width: double.infinity,
                    height: sidePanel ? 68 : 74,
                    rollValue: _lastRollValue,
                    die1: _die1,
                    die2: _die2,
                    isRolling: _isDiceRolling,
                    canRoll: canRoll,
                    accentColor: activeColor,
                    showPrompt: false,
                    onTap: _rollDice,
                    onAnimationComplete: _handleDiceAnimationComplete,
                  ),
                ),
                const SizedBox(height: 8),
                Row(children: [
                  SizedBox(
                    width: 54,
                    height: 54,
                    child: _buildRollResult(compact: true),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: rollButton),
                ]),
              ],
            ),
    );
  }

  Widget _buildRollResult({bool compact = false}) {
    final rolling = _isDiceRolling;
    final hasResult = _lastRollValue > 0 && !rolling;
    final bonus = hasResult && [1, 5, 6, 12].contains(_lastRollValue);
    return Semantics(
      liveRegion: true,
      label: hasResult
          ? 'Last roll $_lastRollValue${bonus ? ', bonus roll' : ''}'
          : 'No roll yet',
      child: Container(
        key: const ValueKey('roll-result'),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bonus ? const Color(0xFF33543E) : const Color(0xFF1F4034),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: bonus
                ? const Color(0xFFFFDE8A)
                : const Color(0xFF456657),
            width: bonus ? 1.5 : 1.0,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              rolling
                  ? '…'
                  : hasResult
                      ? '$_lastRollValue'
                      : '–',
              key: const ValueKey('roll-value'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: compact ? 28 : 34,
                fontWeight: FontWeight.w800,
                color: bonus
                    ? const Color(0xFFFFE596)
                    : const Color(0xFFD8BB83),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvailableMoves() => Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 6,
        children: _game.pendingRolls.map((roll) {
          final enabled = !_game.needsRoll &&
              !_isDiceRolling &&
              !_moveController.isAnimating &&
              !_isCurrentPlayerNpc() &&
              _game.getLegalMoves(specificRollValue: roll.value).isNotEmpty;
          final selected = roll.value == _selectedRollValue;
          return Semantics(
              selected: selected,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size(52, 48),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    backgroundColor:
                        selected ? _goldInlay : const Color(0xFF1C3C32),
                    foregroundColor: selected
                        ? const Color(0xFF102A23)
                        : const Color(0xFFF5EEDD),
                    side: BorderSide(
                        color: selected
                            ? const Color(0xFFFFE69A)
                            : const Color(0xFF52705B),
                        width: selected ? 1.8 : 1.0),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12))),
                onPressed: enabled
                    ? () => setState(() {
                          _selectedRollValue = roll.value;
                          _updateHighlights();
                        })
                    : null,
                child: Text('${roll.value}',
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w800)),
              ));
        }).toList(),
      );

  Widget _buildBoardCanvas() {
    return LayoutBuilder(builder: (context, constraints) {
      final canvasSize = Size(constraints.maxWidth, constraints.maxHeight);
      final rect = DaayakattaiBoardGeometry.boardRect(canvasSize);
      final cell = rect.width / 15;
      final cachedPicture = _ensureStaticBoardPicture(canvasSize);
      return Stack(children: [
        Positioned.fill(
            child: GestureDetector(
          onTapUp: _handleTapUp,
          excludeFromSemantics: true,
          child: AnimatedBuilder(
            animation: Listenable.merge(
                [_pulseController, _moveAnimation, _impactController]),
            builder: (context, _) {
              Offset shakeOffset = Offset.zero;
              if (_impactIsCapture && _impactController.isAnimating) {
                final t = _impactController.value;
                final decay = (1.0 - t) * (1.0 - t);
                shakeOffset = Offset(
                  math.sin(t * 28.0) * 5.0 * decay,
                  math.sin(t * 37.0) * 3.2 * decay,
                );
              }
              return Transform.translate(
                offset: shakeOffset,
                child: RepaintBoundary(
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
                        cachedBoardPicture: cachedPicture,
                        cachedBoardSize: canvasSize,
                        lastMoveFrom: _lastMoveFrom,
                        lastMoveTo: _lastMoveTo,
                        legalDestinations: _legalDestinations,
                        captureDestinations: _captureDestinations,
                        impactCoord: _impactCoord,
                        impactIsCapture: _impactIsCapture,
                        impactProgress: _impactController.isAnimating
                            ? _impactController.value
                            : 0.0,
                        badgeFontFamily:
                            DefaultTextStyle.of(context).style.fontFamily,
                      ),
                      size: Size.infinite),
                ),
              );
            },
          ),
        )),
        ..._buildPieceActions(rect, cell),
        for (int arm = 0; arm < 4; arm++)
          if (_game.players.any((p) => p.armIndex % 4 == arm))
            Positioned(
              left: rect.left + (arm == 0 || arm == 3 ? .38 : 10.26) * cell,
              top: arm < 2
                  ? rect.top + 4.38 * cell
                  : rect.top + 10.62 * cell - math.min(1.22 * cell, 44),
              width: 4.36 * cell,
              height: math.min(1.22 * cell, 44),
              child: _buildHomeName(arm, cell),
            ),
        Positioned(
          top: 8,
          left: 0,
          right: 0,
          child: Center(child: _buildFloatingToast()),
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
        padding: const EdgeInsets.symmetric(horizontal: 6),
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
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (active) ...[
                Icon(
                  Icons.play_arrow_rounded,
                  size: (font * 1.15).clamp(16.0, 22.0),
                  color: const Color(0xFF102A23),
                ),
                const SizedBox(width: 2),
              ],
              Text(
                members.length > 1
                    ? '$displayName +${members.length - 1}'
                    : displayName,
                textAlign: TextAlign.center,
                maxLines: 1,
                style: TextStyle(
                    fontSize: font,
                    height: 1.05,
                    fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                    color: active
                        ? const Color(0xFF102A23)
                        : const Color(0xFFF5EEDD))),
            ],
          ),
        ),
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
      _showToast(
        '▶ ${_playerDisplayName(_game.currentPlayer.id)}',
        accent: _teamColor(_game.currentPlayer.teamId),
        duration: const Duration(milliseconds: 1300),
      );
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
      if (_game.needsRoll && [1, 5, 6, 12].contains(_lastRollValue)) {
        _audio.playBonusRollSound();
        _showToast(
          '$_lastRollValue! மீண்டும் எறி / Roll again',
          accent: _teamColor(_game.currentPlayer.teamId),
          duration: const Duration(milliseconds: 1300),
        );
      }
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
    _toastTimer?.cancel();
    _staticBoardPicture?.dispose();
    _pulseController.dispose();
    _moveAnimation.dispose();
    _moveController.dispose();
    _turnGlowController.dispose();
    _victoryController.dispose();
    _impactController.dispose();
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
      final move = _pendingMove!;
      final movingPlayer = move.playerId;
      final movingTeam = _game.players[movingPlayer].teamId;
      final fromCell = _activeFromCell;
      final lastWaypoint = _activeMoveWaypoints.isNotEmpty
          ? _activeMoveWaypoints.last
          : null;
      final toCoord = (lastWaypoint != null && lastWaypoint.x >= 0)
          ? lastWaypoint
          : (move.kind == MoveKind.finish
              ? _game.players[movingPlayer].endGateCoordinate
              : null);
      final result =
          _game.applyMove(move, consumedRollValue: rollToConsume);
      _cutCounts.update(movingPlayer, (count) => count + result.cutPieces.length,
          ifAbsent: () => result.cutPieces.length);
      _lastMoveFrom = (fromCell != null && fromCell.x >= 0) ? fromCell : null;
      _lastMoveTo = toCoord;
      _impactCoord = toCoord;
      _impactIsCapture = result.cutPieces.isNotEmpty;
      if (_impactCoord != null) {
        _impactController.forward(from: 0);
      }
      _movingPieceKey = null;
      _activeFromCell = null;
      _activeMoveWaypoints = [];
      _pendingMove = null;
      _pendingRollValue = null;
      _destinationHighlight = null;
      _validPieceKeys.clear();
      _legalDestinations = const {};
      _captureDestinations = const {};
      _pulseController.stop();
      _pulseController.value = 0;

      // Tiered SFX & tactile feedback (game-feel + audio-design)
      if (result.cutPieces.isNotEmpty) {
        HapticFeedback.heavyImpact();
        _audio.playCaptureSound();
        _audio.speakCut();
        _showToast(
          'வெட்டு! மீண்டும் எறி / Cut! Roll again',
          accent: _teamColor(movingTeam),
        );
      } else if (move.kind == MoveKind.finish) {
        HapticFeedback.mediumImpact();
        _audio.playPieceFinishSound();
      } else {
        _audio.playMarbleTapSound();
      }
      if (_game.isGameOver) {
        _audio.playVictoryFanfare();
        _audio.speakVictory(_game.winningTeamId ?? 0);
      }

      if (_game.isGameOver) {
        _handleGameFinished();
      } else {
        if (result.turnEnded) {
          _selectedRollValue = null;
          _audio.speakTurn(_playerDisplayName(_game.currentPlayer.id));
          _showToast(
            '▶ ${_playerDisplayName(_game.currentPlayer.id)}',
            accent: _teamColor(_game.currentPlayer.teamId),
            duration: const Duration(milliseconds: 1300),
          );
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

    HapticFeedback.mediumImpact();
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
        _legalDestinations = const {};
        _captureDestinations = const {};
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
        final nextLegalDest = <BoardCoordinate>{};
        final nextCaptureDest = <BoardCoordinate>{};
        final player = _game.currentPlayer;
        for (final move in legalMoves) {
          final piece = player.pieces[move.pieceId];
          final rollVal = move.rollValue > 0
              ? move.rollValue
              : (_selectedRollValue ?? 1);
          final path = _game.getMovePath(move, piece, rollVal);
          if (path.isEmpty) continue;
          final dest = path.last;
          if (dest.x < 0 || dest.y < 0 || move.kind == MoveKind.finish) {
            continue;
          }
          nextLegalDest.add(dest);
          if (!Board.malaiCells.contains(dest)) {
            final oppByTeam = <int, int>{};
            for (final other in _game.players) {
              if (other.teamId == player.teamId) continue;
              for (final op in other.pieces) {
                if ((op.state == PieceState.outer ||
                        op.state == PieceState.inner) &&
                    op.coordinate == dest) {
                  oppByTeam[other.teamId] = (oppByTeam[other.teamId] ?? 0) + 1;
                }
              }
            }
            if (oppByTeam.values.any((count) => count == 1)) {
              nextCaptureDest.add(dest);
            }
          }
        }
        _legalDestinations = nextLegalDest;
        _captureDestinations = nextCaptureDest;
        if (!_pulseController.isAnimating) {
          _pulseController.repeat(reverse: true);
        }
      } else {
        _validPieceKeys.clear();
        _legalDestinations = const {};
        _captureDestinations = const {};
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
    HapticFeedback.lightImpact();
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
