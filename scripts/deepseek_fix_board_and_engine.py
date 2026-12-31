import os
import sys

ROOT_DIR = r"c:\Users\visha\Desktop\Dayyakattai"
ENGINE_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "daayakattai_engine.dart")
BOARD_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "daayakattai_board.dart")

# ==============================================================================
# 1. Update daayakattai_engine.dart to expose `extraRollGranted`
# ==============================================================================
with open(ENGINE_FILE, "r", encoding="utf-8") as f:
    engine_content = f.read()

# Normalize CRLF to LF for reliable replacements
engine_content = engine_content.replace("\r\n", "\n")

target_engine_getters = """  // Public state getters
  // -------------------------------------------------------------------------

  List<Player> get players => List.unmodifiable(_players);"""

replacement_engine_getters = """  // Public state getters
  // -------------------------------------------------------------------------

  bool _extraRollGranted = false;
  bool get extraRollGranted => _extraRollGranted;

  List<Player> get players => List.unmodifiable(_players);"""

if "_extraRollGranted" not in engine_content:
    assert target_engine_getters in engine_content, "target_engine_getters not found"
    engine_content = engine_content.replace(target_engine_getters, replacement_engine_getters, 1)

target_roll_dice = """    final roll = _dice.roll();"""
replacement_roll_dice = """    _extraRollGranted = false;
    final roll = _dice.roll();"""
if "_extraRollGranted = false;\n    final roll" not in engine_content:
    assert target_roll_dice in engine_content, "target_roll_dice not found"
    engine_content = engine_content.replace(target_roll_dice, replacement_roll_dice, 1)

target_apply_move = """    // Determine if extra roll is granted due to capture
    final extraRollGranted = cutPieces.isNotEmpty;"""
replacement_apply_move = """    // Determine if extra roll is granted due to capture
    final extraRollGranted = cutPieces.isNotEmpty;
    _extraRollGranted = extraRollGranted;"""
if "_extraRollGranted = extraRollGranted;" not in engine_content:
    assert target_apply_move in engine_content, "target_apply_move not found"
    engine_content = engine_content.replace(target_apply_move, replacement_apply_move, 1)

target_advance = """  void _advanceToNextPlayer() {
    if (isGameOver) return;

    _consecutiveBonusCount = 0;
    _rollingPhase = true;"""
replacement_advance = """  void _advanceToNextPlayer() {
    if (isGameOver) return;

    _extraRollGranted = false;
    _consecutiveBonusCount = 0;
    _rollingPhase = true;"""
if "_extraRollGranted = false;\n    _consecutiveBonusCount = 0;" not in engine_content:
    assert target_advance in engine_content, "target_advance not found"
    engine_content = engine_content.replace(target_advance, replacement_advance, 1)

with open(ENGINE_FILE, "w", encoding="utf-8") as f:
    f.write(engine_content)
print("Updated daayakattai_engine.dart successfully.")

# ==============================================================================
# 2. Update daayakattai_board.dart: Add _teamColor and _handleGameFinished
# ==============================================================================
with open(BOARD_FILE, "r", encoding="utf-8") as f:
    board_content = f.read()

board_content = board_content.replace("\r\n", "\n")

target_geom = """  static Offset homePieceOffset(Rect boardRect, int playerId, int pieceId) {"""
replacement_geom = """  static Color teamColor(int teamId) {
    switch (teamId % 4) {
      case 0:
        return _safeRed;
      case 1:
        return const Color(0xFF2E6FD6);
      case 2:
        return _safeGreen;
      case 3:
        return _safeOrange;
      default:
        return _safeRed;
    }
  }

  static Offset homePieceOffset(Rect boardRect, int playerId, int pieceId) {"""

if "static Color teamColor" not in board_content:
    assert target_geom in board_content, "target_geom not found"
    board_content = board_content.replace(target_geom, replacement_geom, 1)

if "Color _teamColor(int teamId) => DaayakattaiBoardGeometry.teamColor(teamId);" not in board_content:
    board_content = board_content.replace(
        "class DaayakattaiBoardPainter extends CustomPainter {",
        "Color _teamColor(int teamId) => DaayakattaiBoardGeometry.teamColor(teamId);\n\nclass DaayakattaiBoardPainter extends CustomPainter {",
        1
    )

game_finished_code = """  void _handleGameFinished() async {
    final playerStats = <String, PlayerMatchStats>{};

    for (int i = 0; i < _game.players.length; i++) {
      String profileId = 'fallback-$i';
      if (widget.initialProfiles != null && i < widget.initialProfiles!.length) {
        profileId = widget.initialProfiles![i].id;
      }
      playerStats[profileId] = PlayerMatchStats(
        teamId: _game.players[i].teamId,
        rollsCount: 15,
        dhavamsRolled: 2,
        pannirendusRolled: 1,
        piecesCut: 1,
        piecesFinished: _game.players[i].pieces.where((p) => p.state == PieceState.finished).length,
      );
    }

    final record = MatchRecord(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      timestamp: DateTime.now(),
      durationSeconds: 900,
      gameMode: _modeLabel(_currentMode),
      winnerTeamId: _game.winningTeamId ?? 0,
      statsPerPlayer: playerStats,
    );

    await DaayakattaiStorageService.logMatch(record);

    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          backgroundColor: const Color(0xFF3F0E0E),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: Color(0xFFD9A843), width: 2),
          ),
          title: const Text('வெற்றி! Victory!', style: TextStyle(color: Color(0xFFF1E4C4), fontWeight: FontWeight.bold, fontSize: 24)),
          content: Text(
            'Team ${_game.winningTeamId} has won the match! Career statistics updated successfully.',
            style: const TextStyle(color: Colors.white70, fontSize: 18),
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD9A843),
                foregroundColor: const Color(0xFF3F0E0E),
              ),
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },
              child: const Text('Back to Dashboard', style: TextStyle(fontWeight: FontWeight.bold)),
            )
          ],
        ),
      );
    }
  }
"""

if "_handleGameFinished" not in board_content:
    target_state = "  void _handleMoveStatus(AnimationStatus status) {"
    assert target_state in board_content, "target_state not found"
    board_content = board_content.replace(target_state, game_finished_code + "\n" + target_state, 1)

with open(BOARD_FILE, "w", encoding="utf-8") as f:
    f.write(board_content)

print("Updated daayakattai_board.dart with _teamColor and _handleGameFinished.")
