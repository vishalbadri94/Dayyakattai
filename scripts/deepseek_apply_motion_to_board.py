import os
import sys
import re

ROOT_DIR = r"c:\Users\visha\Desktop\Dayyakattai"
BOARD_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "daayakattai_board.dart")

with open(BOARD_FILE, "r", encoding="utf-8") as f:
    content = f.read()

# 1. Update DaayakattaiBoardPainter fields and constructor
old_constructor = """class DaayakattaiBoardPainter extends CustomPainter {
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
  });"""

new_constructor = """class DaayakattaiBoardPainter extends CustomPainter {
  final DaayakattaiGame game;
  final Set<String> validPieceKeys;
  final double pulse;
  final String? movingPieceKey;
  final BoardCoordinate? moveFromCell;
  final List<BoardCoordinate>? moveWaypoints;
  final double moveProgress;

  DaayakattaiBoardPainter({
    required this.game,
    required this.validPieceKeys,
    required this.pulse,
    this.movingPieceKey,
    this.moveFromCell,
    this.moveWaypoints,
    this.moveProgress = 0.0,
  });"""

assert old_constructor in content, "old_constructor not found in daayakattai_board.dart"
content = content.replace(old_constructor, new_constructor, 1)

# 2. Update _drawPieces and _drawMarble and shouldRepaint in DaayakattaiBoardPainter
# Find the range from `void _drawPieces` to `shouldRepaint`
piece_drawing_target = """  void _drawPieces(Canvas canvas, Rect boardRect, double cellW, double cellH) {"""
should_repaint_end = """  @override
  bool shouldRepaint(covariant DaayakattaiBoardPainter oldDelegate) {
    return pulse != oldDelegate.pulse ||
        moveProgress != oldDelegate.moveProgress ||
        movingPieceKey != oldDelegate.movingPieceKey ||
        validPieceKeys.length != oldDelegate.validPieceKeys.length;
  }"""

new_pieces_and_marble = """  void _drawPieces(Canvas canvas, Rect boardRect, double cellW, double cellH) {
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

        // Handle moving piece physical cell-by-cell hopping along waypoints
        if (key == movingPieceKey && moveFromCell != null && moveWaypoints != null && moveWaypoints!.isNotEmpty) {
          final Offset startOffset = moveFromCell!.x == -1
              ? DaayakattaiBoardGeometry.homePieceOffset(boardRect, player.id, piece.id)
              : DaayakattaiBoardGeometry.cellCenter(boardRect, moveFromCell!.x, moveFromCell!.y);

          final List<Offset> trajectory = [startOffset];
          for (final coord in moveWaypoints!) {
            if (coord.x == -2) {
              trajectory.add(DaayakattaiBoardGeometry.cellCenter(boardRect, 7, 7));
            } else {
              trajectory.add(DaayakattaiBoardGeometry.cellCenter(boardRect, coord.x, coord.y));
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
            final double hopHeight = 4.0 * hopApex * localProgress * (1.0 - localProgress);

            // Marble airborne center
            center = groundPos - Offset(0, hopHeight);

            // Airborne scale
            final double baseR = cellW * 0.35;
            final double scaledR = baseR * (1.0 + 0.15 * math.sin(localProgress * math.pi));

            // Dynamic ground-anchored drop shadow
            final Offset shadowAnchor = groundPos + Offset(scaledR * 0.15, scaledR * 0.20 + hopHeight * 0.15);
            final double shadowBlur = (scaledR * 0.25) + hopHeight * 0.3;
            final double shadowOpacity = (0.32 - 0.10 * (hopHeight / hopApex)).clamp(0.12, 0.35);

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
            _drawMarble(canvas, center, scaledR, marbleColor, isSelected, skipDefaultShadow: true);
            continue;
          }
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
  }

  @override
  bool shouldRepaint(covariant DaayakattaiBoardPainter oldDelegate) {
    return pulse != oldDelegate.pulse ||
        moveProgress != oldDelegate.moveProgress ||
        movingPieceKey != oldDelegate.movingPieceKey ||
        moveWaypoints != oldDelegate.moveWaypoints ||
        validPieceKeys.length != oldDelegate.validPieceKeys.length;
  }"""

idx1 = content.find(piece_drawing_target)
idx2 = content.find(should_repaint_end)
assert idx1 != -1 and idx2 != -1, "piece drawing range not found"
content = content[:idx1] + new_pieces_and_marble + content[idx2 + len(should_repaint_end):]

# 3. Update _DaayakattaiBoardState fields
old_state_fields = """  Set<String> _validPieceKeys = <String>{}; // formatted as "playerId-pieceId"
  String? _movingPieceKey;
  BoardCoordinate? _moveFromCell;
  BoardCoordinate? _moveToCell;
  Move? _pendingMove;
  Language _selectedLanguage = Language.tamil;
  final DaayakattaiAudioService _audio = DaayakattaiAudioService();"""

new_state_fields = """  Set<String> _validPieceKeys = <String>{}; // formatted as "playerId-pieceId"
  String? _movingPieceKey;
  BoardCoordinate? _activeFromCell;
  List<BoardCoordinate> _activeMoveWaypoints = [];
  int? _selectedRollValue;
  bool _isDiceRolling = false;
  int _die1 = 0;
  int _die2 = 0;
  Move? _pendingMove;
  Language _selectedLanguage = Language.tamil;
  final DaayakattaiAudioService _audio = DaayakattaiAudioService();"""

assert old_state_fields in content, "old_state_fields not found"
content = content.replace(old_state_fields, new_state_fields, 1)

# 4. Update _resetGame
old_reset = """  void _resetGame(GameMode mode) {
    setState(() {
      _currentMode = mode;
      _game = DaayakattaiGame(mode: mode);
      _validPieceKeys.clear();
      _movingPieceKey = null;
      _moveFromCell = null;
      _moveToCell = null;
      _pendingMove = null;
      _pulseController.stop();
      _pulseController.value = 0;
    });
  }"""

new_reset = """  void _resetGame(GameMode mode) {
    setState(() {
      _currentMode = mode;
      _game = DaayakattaiGame(mode: mode);
      _validPieceKeys.clear();
      _movingPieceKey = null;
      _activeFromCell = null;
      _activeMoveWaypoints = [];
      _selectedRollValue = null;
      _isDiceRolling = false;
      _pendingMove = null;
      _pulseController.stop();
      _pulseController.value = 0;
    });
  }"""

assert old_reset in content, "old_reset not found"
content = content.replace(old_reset, new_reset, 1)

# 5. Add _buildTurnAndRollBankBar and _teamDirection helpers, and update build()
old_build_top = """        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              Text(
                'Player ${_game.currentPlayer.id + 1} 🎯 Rolls: ${_game.pendingRolls.isEmpty ? "-" : _game.pendingRolls.map((r) => r.value).join(", ")}',
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          ),
        ),"""

new_build_top = """        _buildTurnAndRollBankBar(),"""

assert old_build_top in content, "old_build_top not found"
content = content.replace(old_build_top, new_build_top, 1)

# Update CustomPaint in build()
old_custom_paint = """                  painter: DaayakattaiBoardPainter(
                    game: _game,
                    validPieceKeys: _validPieceKeys,
                    pulse: _pulseController.value,
                    movingPieceKey: _movingPieceKey,
                    moveFromCell: _moveFromCell,
                    moveToCell: _moveToCell,
                    moveProgress: _moveAnimation.value,
                  ),"""

new_custom_paint = """                  painter: DaayakattaiBoardPainter(
                    game: _game,
                    validPieceKeys: _validPieceKeys,
                    pulse: _pulseController.value,
                    movingPieceKey: _movingPieceKey,
                    moveFromCell: _activeFromCell,
                    moveWaypoints: _activeMoveWaypoints,
                    moveProgress: _moveAnimation.value,
                  ),"""

assert old_custom_paint in content, "old_custom_paint not found"
content = content.replace(old_custom_paint, new_custom_paint, 1)

# Update dice widget in build()
old_dice_section = """              // Animated dice display
              DiceAnimationWidget(
                rollValue: _game.currentRoll?.value ?? 0,
                isRolling: false,
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _game.needsRoll ? _rollDice : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD9A843),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'தாயம் எறி / Roll Dice',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ),"""

new_dice_section = """              // Animated dice sticks display
              DiceAnimationWidget(
                rollValue: _game.currentRoll?.value ?? 0,
                die1: _die1,
                die2: _die2,
                isRolling: _isDiceRolling,
                canRoll: _game.needsRoll && !_moveController.isAnimating && !_isDiceRolling,
                onTap: _rollDice,
                onAnimationComplete: () {
                  setState(() {
                    _isDiceRolling = false;
                  });
                  if (_game.currentRoll != null) {
                    _audio.speakRoll(_game.currentRoll!.value);
                  }
                  if (_game.consecutiveBonusCount == 0 && (_game.currentRoll?.grantsExtra ?? false)) {
                    _audio.speakForfeit();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Three consecutive bonus rolls! Turn forfeited.')),
                    );
                  }
                  _updateHighlights();
                },
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: (_game.needsRoll && !_isDiceRolling && !_moveController.isAnimating) ? _rollDice : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD9A843),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    _isDiceRolling ? '🎲 உருள்கிறது... / Rolling...' : 'தாயம் எறி / Roll Dice',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ),"""

assert old_dice_section in content, "old_dice_section not found"
content = content.replace(old_dice_section, new_dice_section, 1)

# 6. Replace _handleMoveStatus, _rollDice, _updateHighlights, _handleTapUp, _executeMove
old_methods_start = """  void _handleMoveStatus(AnimationStatus status) {"""
old_methods_end = """    _moveController.forward(from: 0);
  }"""

idx_m1 = content.find(old_methods_start)
idx_m2 = content.find(old_methods_end)
assert idx_m1 != -1 and idx_m2 != -1, "state methods not found"

new_state_methods = """  Widget _buildTurnAndRollBankBar() {
    final currentPlayer = _game.currentPlayer;
    final teamId = currentPlayer.teamId;
    final playerColor = _teamColor(teamId);
    final isCutBonus = _game.extraRollGranted;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF2B0A0A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD9A843), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              // Player avatar circle with glowing ring
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: playerColor,
                  border: Border.all(color: const Color(0xFFD9A843), width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: playerColor.withOpacity(0.6),
                      blurRadius: 8,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    'P${currentPlayer.id + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      shadows: [Shadow(color: Colors.black, blurRadius: 3)],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Player info & turn prompt
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Player ${currentPlayer.id + 1} (${_teamDirection(teamId)})',
                      style: const TextStyle(
                        color: Color(0xFFD9A843),
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      _game.needsRoll
                          ? '🎲 தாயம் எறி / Roll Dice'
                          : '🎯 காயைத் தேர்வு செய் / Select Pawn',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              // Extra turn bonus badge
              if (isCutBonus)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD9A843),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    '🎉 வெட்டு போனஸ்!',
                    style: TextStyle(
                      color: Color(0xFF2B0A0A),
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
            ],
          ),
          // Interactive Roll Bank chips
          if (_game.pendingRolls.isNotEmpty) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _game.pendingRolls.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final roll = _game.pendingRolls[index];
                  final isSelected = roll.value == _selectedRollValue;
                  final rollNames = {
                    1: 'தாயம்',
                    2: 'இரண்டு',
                    3: 'மூன்று',
                    4: 'நான்கு',
                    5: 'வைகல்',
                    6: 'ஆறு',
                    12: 'பன்னிரண்டு',
                  };

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedRollValue = roll.value;
                        _updateHighlights();
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFFD9A843) : const Color(0xFF3F0E0E),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: const Color(0xFFD9A843),
                          width: isSelected ? 2.5 : 1.0,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: const Color(0xFFD9A843).withOpacity(0.5),
                                  blurRadius: 8,
                                  spreadRadius: 1,
                                ),
                              ]
                            : null,
                      ),
                      child: Center(
                        child: Text(
                          '${roll.value} (${rollNames[roll.value] ?? ''})',
                          style: TextStyle(
                            color: isSelected ? const Color(0xFF2B0A0A) : const Color(0xFFD9A843),
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _teamDirection(int teamId) {
    switch (teamId) {
      case 0:
        return 'North / வடக்கு';
      case 1:
        return 'East / கிழக்கு';
      case 2:
        return 'South / தெற்கு';
      case 3:
        return 'West / மேற்கு';
      default:
        return '';
    }
  }

  void _handleMoveStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    if (_pendingMove == null) return;

    setState(() {
      final result = _game.applyMove(_pendingMove!, consumedRollValue: _selectedRollValue);
      _movingPieceKey = null;
      _activeFromCell = null;
      _activeMoveWaypoints = [];
      _pendingMove = null;
      _validPieceKeys.clear();
      _pulseController.stop();
      _pulseController.value = 0;

      // Audio feedback after move
      if (result.cutPieces.isNotEmpty) {
        _audio.speakCut();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🎉 வெட்டு! எதிரி காய் வீழ்த்தப்பட்டது! கூடுதல் வாய்ப்பு! / Opponent cut! Extra roll awarded!'),
            backgroundColor: Color(0xFFD9A843),
            duration: Duration(seconds: 2),
          ),
        );
      } else if (_game.isGameOver) {
        _audio.speakVictory(_game.winningTeamId ?? 0);
      }

      if (_game.isGameOver) {
        _handleGameFinished();
      } else {
        if (result.turnEnded) {
          _selectedRollValue = null;
          _audio.speakTurn('Player ${_game.currentPlayer.id + 1}');
        } else {
          if (_game.hasPendingRolls) {
            _selectedRollValue = _game.pendingRolls.first.value;
          }
        }
        _updateHighlights();
      }
    });
  }

  void _rollDice() {
    if (_moveController.isAnimating || !_game.needsRoll || _isDiceRolling) return;

    setState(() {
      _isDiceRolling = true;
      final roll = _game.rollDice();
      _die1 = roll.die1;
      _die2 = roll.die2;
    });
  }

  void _updateHighlights() {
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

      // If player has pending rolls but no legal moves, auto-skip the roll to advance
      if (_game.hasPendingRolls && !_game.needsRoll) {
        Future.delayed(const Duration(milliseconds: 1200), () {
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
  }

  void _handleTapUp(TapUpDetails details) {
    if (!_game.hasPendingRolls || _moveController.isAnimating || _movingPieceKey != null) {
      return;
    }

    final RenderBox? box = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;

    final Offset local = box.globalToLocal(details.globalPosition);
    final Rect rect = DaayakattaiBoardGeometry.boardRect(box.size);
    if (!rect.contains(local)) return;

    final double cellW = rect.width / _gridSize;
    final double cellH = rect.height / _gridSize;

    final int row = ((local.dy - rect.top) ~/ cellH).clamp(0, _gridSize - 1).toInt();
    final int col = ((local.dx - rect.left) ~/ cellW).clamp(0, _gridSize - 1).toInt();

    final player = _game.currentPlayer;
    final legalMoves = _game.getLegalMoves(specificRollValue: _selectedRollValue);

    for (final move in legalMoves) {
      final piece = player.pieces[move.pieceId];

      bool tapped = false;
      if (piece.state == PieceState.home) {
        tapped = DaayakattaiBoardGeometry.isUnusedCorner(row, col) &&
            ((player.teamId == 0 && row >= 2 && row < 4 && col >= 2 && col < 4) ||
             (player.teamId == 1 && row >= 2 && row < 4 && col >= 11 && col < 13) ||
             (player.teamId == 2 && row >= 11 && row < 13 && col >= 11 && col < 13) ||
             (player.teamId == 3 && row >= 11 && row < 13 && col >= 2 && col < 4));
      } else {
        final coord = piece.coordinate;
        tapped = (coord != null && coord.x == row && coord.y == col);
      }

      if (tapped) {
        _executeMove(move, piece);
        break;
      }
    }
  }

  void _executeMove(Move move, Piece piece) {
    final rollUsed = move.rollValue > 0
        ? move.rollValue
        : (_selectedRollValue ?? (_game.hasPendingRolls ? _game.pendingRolls.first.value : 1));

    final waypoints = _game.getMovePath(move, piece, rollUsed);

    setState(() {
      _activeFromCell = piece.state == PieceState.home
          ? const BoardCoordinate(-1, -1)
          : piece.coordinate;
      _activeMoveWaypoints = waypoints;
      _pendingMove = move;
      _movingPieceKey = '${_game.currentPlayerIndex}-${piece.id}';
      _validPieceKeys.clear();
      _pulseController.stop();
      _pulseController.value = 0;
    });

    final hopCount = math.max(1, waypoints.length);
    _moveController.duration = Duration(milliseconds: math.max(300, 160 * hopCount));
    _moveController.forward(from: 0);
  }"""

content = content[:idx_m1] + new_state_methods + content[idx_m2 + len(old_methods_end):]

with open(BOARD_FILE, "w", encoding="utf-8") as f:
    f.write(content)

print(f"Successfully applied hopping motion and turn chance updates to {BOARD_FILE}!")
