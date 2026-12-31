import os
import sys

ROOT_DIR = r"c:\Users\visha\Desktop\Dayyakattai"
PAINTER_FILE = os.path.join(ROOT_DIR, "scripts", "deepseek_painter_clean.dart")
BOARD_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "daayakattai_board.dart")

with open(PAINTER_FILE, "r", encoding="utf-8") as f:
    painter_code = f.read()

# Fix piece drawing in painter_code to match Piece class in daayakattai_engine.dart
fixed_piece_drawing = """
  void _drawPieces(Canvas canvas, Rect boardRect, double cellW, double cellH) {
    // Group pieces by cell center for stacking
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

        // Handle moving piece interpolation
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
"""

# Replace _drawPieces implementation in painter_code
import re
painter_code_fixed = re.sub(
    r"void _drawPieces\(Canvas canvas, Rect boardRect, double cellW, double cellH\) \{.*?\n  void _drawMarble",
    fixed_piece_drawing + "\n  void _drawMarble",
    painter_code,
    flags=re.DOTALL
)

header = """import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'daayakattai_engine.dart';
import 'services/daayakattai_storage_service.dart';
import 'services/daayakattai_audio_service.dart';
import 'widgets/dice_animation_widget.dart';
import 'services/daayakattai_share_service.dart';

const int _gridSize = 15;

const Color _woodBg = Color(0xFF3E2212);
const Color _woodGrain = Color(0xFF241006);
const Color _cellMaple = Color(0xFFF5EACD);
const Color _cellBorder = Color(0xFF2A1508);
const Color _goldInlay = Color(0xFFD9A843);
const Color _brass = Color(0xFFD4AF37);
const Color _safeRed = Color(0xFFD62E2E);
const Color _safePurple = Color(0xFF7B2CBF);
const Color _safeGreen = Color(0xFF2E9E4F);
const Color _safeOrange = Color(0xFFE85D04);

enum DaayakattaiTeam { red, blue, green, yellow }

extension DaayakattaiTeamX on DaayakattaiTeam {
  Color get color {
    switch (this) {
      case DaayakattaiTeam.red:
        return const Color(0xFFD62E2E);
      case DaayakattaiTeam.blue:
        return const Color(0xFF2E6FD6);
      case DaayakattaiTeam.green:
        return const Color(0xFF2E9E4F);
      case DaayakattaiTeam.yellow:
        return const Color(0xFFF4C531);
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
      case DaayakattaiTeam.yellow:
        return 'Yellow Team';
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
    if ((row == 0 && col == 7) || (row == 7 && col == 0) ||
        (row == 7 && col == 14) || (row == 14 && col == 7)) {
      return true;
    }
    // Gates
    if ((row == 5 && col == 7) || (row == 7 && col == 5) ||
        (row == 7 && col == 9) || (row == 9 && col == 7)) {
      return true;
    }
    // Junctions
    if ((row == 5 && col == 5) || (row == 5 && col == 9) ||
        (row == 9 && col == 5) || (row == 9 && col == 9)) {
      return true;
    }
    return false;
  }

  static Rect boardRect(Size size) {
    final double side = math.min(size.width, size.height) - 10.0;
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

  static Offset homePieceOffset(Rect boardRect, int playerId, int pieceId) {
    final double cellW = boardRect.width / _gridSize;
    final double cellH = boardRect.height / _gridSize;

    double cornerCenterX = 0;
    double cornerCenterY = 0;

    final int teamId = playerId % 4;
    switch (teamId) {
      case 0: // Top-Left corner (Red/Purple home)
        cornerCenterX = boardRect.left + 2.5 * cellW;
        cornerCenterY = boardRect.top + 2.5 * cellH;
        break;
      case 1: // Top-Right corner (Green/Blue home)
        cornerCenterX = boardRect.left + 12.0 * cellW;
        cornerCenterY = boardRect.top + 2.5 * cellH;
        break;
      case 2: // Bottom-Right corner (Orange/Red home)
        cornerCenterX = boardRect.left + 12.0 * cellW;
        cornerCenterY = boardRect.top + 12.0 * cellH;
        break;
      case 3: // Bottom-Left corner (Purple/Blue home)
        cornerCenterX = boardRect.left + 2.5 * cellW;
        cornerCenterY = boardRect.top + 12.0 * cellH;
        break;
    }

    final int row = pieceId ~/ 2;
    final int col = pieceId % 2;
    final double dx = (col - 0.5) * cellW * 1.1;
    final double dy = (row - 0.5) * cellH * 1.1;
    return Offset(cornerCenterX + dx, cornerCenterY + dy);
  }
}
"""

with open(BOARD_FILE, "r", encoding="utf-8") as f:
    cur_board = f.read()

widget_marker = "class DaayakattaiBoard extends StatefulWidget"
widget_code = widget_marker + cur_board.split(widget_marker)[1]

final_file_content = header + "\n" + painter_code_fixed.strip() + "\n\n" + widget_code.strip() + "\n"

with open(BOARD_FILE, "w", encoding="utf-8") as f:
    f.write(final_file_content)

print(f"Successfully wrote {BOARD_FILE} ({len(final_file_content)} bytes).")
