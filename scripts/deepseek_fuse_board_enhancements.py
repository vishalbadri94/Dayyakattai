import os
import sys

ROOT_DIR = r"c:\Users\visha\Desktop\Dayyakattai"
BOARD_FILE = os.path.join(ROOT_DIR, "daayakattai_app", "lib", "daayakattai_board.dart")

with open(BOARD_FILE, "r", encoding="utf-8") as f:
    content = f.read().replace("\r\n", "\n")

# 1. Update _rollDice to play metallic clatter immediately
target_roll_dice = """  void _rollDice() {
    if (_moveController.isAnimating || !_game.needsRoll || _isDiceRolling) return;

    setState(() {
      _isDiceRolling = true;
      final roll = _game.rollDice();
      _die1 = roll.die1;
      _die2 = roll.die2;
    });
  }"""

replacement_roll_dice = """  void _rollDice() {
    if (_moveController.isAnimating || !_game.needsRoll || _isDiceRolling) return;

    // Play authentic South Indian metallic brass dice clatter immediately
    _audio.playDiceRollSound();

    setState(() {
      _isDiceRolling = true;
      final roll = _game.rollDice();
      _die1 = roll.die1;
      _die2 = roll.die2;
    });
  }"""

assert target_roll_dice in content, "target_roll_dice not found"
content = content.replace(target_roll_dice, replacement_roll_dice, 1)

# 2. Update DiceAnimationWidget onAnimationComplete to reliably handle 3-strike forfeit
target_dice_anim = """              // Animated dice sticks display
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
              ),"""

replacement_dice_anim = """              // Animated dice sticks display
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

                  if (_game.wasLastRollForfeited) {
                    // 3-strike consecutive bonus roll forfeiture
                    _audio.speakForfeit();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          '3 முறை போனஸ்! உங்கள் முறை பறிபோனது! / 3 Consecutive Bonuses! Turn Forfeited.',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        backgroundColor: Color(0xFF8B1E1E),
                        duration: Duration(seconds: 3),
                      ),
                    );
                  } else if (_game.currentRoll != null) {
                    _audio.speakRoll(_game.currentRoll!.value);
                  }

                  _updateHighlights();
                },
              ),"""

assert target_dice_anim in content, "target_dice_anim not found"
content = content.replace(target_dice_anim, replacement_dice_anim, 1)

# 3. Update _handleMoveStatus to play wooden marble landing tap
target_move_status = """      // Audio feedback after move
      if (result.cutPieces.isNotEmpty) {"""

replacement_move_status = """      // Play tactile wooden marble tap sound on landing
      _audio.playMarbleTapSound();

      // Audio feedback after move
      if (result.cutPieces.isNotEmpty) {"""

assert target_move_status in content, "target_move_status not found"
content = content.replace(target_move_status, replacement_move_status, 1)

# 4. Update _updateHighlights auto-skip to display feedback banner
target_auto_skip = """      // If player has pending rolls but no legal moves, auto-skip the roll to advance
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
      }"""

replacement_auto_skip = """      // If player has pending rolls but no legal moves, show notice and auto-skip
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
      }"""

assert target_auto_skip in content, "target_auto_skip not found"
content = content.replace(target_auto_skip, replacement_auto_skip, 1)

# 5. Update _buildTurnAndRollBankBar for 46px height and disabled/enabled states
target_roll_bank_bar = """          // Interactive Roll Bank chips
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
          ],"""

replacement_roll_bank_bar = """          // Interactive Roll Bank chips
          if (_game.pendingRolls.isNotEmpty) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 46,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _game.pendingRolls.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final roll = _game.pendingRolls[index];
                  final hasMoves = _game.getLegalMoves(specificRollValue: roll.value).isNotEmpty;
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
                  final rollName = rollNames[roll.value] ?? '';

                  if (!hasMoves) {
                    // Disabled / unplayable roll chip
                    return Opacity(
                      opacity: 0.42,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1F0808),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white24, width: 1.0),
                        ),
                        child: Center(
                          child: Text(
                            '${roll.value} ($rollName) • வாய்ப்பில்லை',
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    );
                  }

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedRollValue = roll.value;
                        _updateHighlights();
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFFD9A843) : const Color(0xFF3F0E0E),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: const Color(0xFFD9A843),
                          width: isSelected ? 2.5 : 1.2,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: const Color(0xFFD9A843).withOpacity(0.6),
                                  blurRadius: 10,
                                  spreadRadius: 1.5,
                                ),
                              ]
                            : null,
                      ),
                      child: Center(
                        child: Text(
                          '${roll.value} ($rollName)',
                          style: TextStyle(
                            color: isSelected ? const Color(0xFF2B0A0A) : const Color(0xFFD9A843),
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],"""

assert target_roll_bank_bar in content, "target_roll_bank_bar not found"
content = content.replace(target_roll_bank_bar, replacement_roll_bank_bar, 1)

# 6. Update _handleTapUp with Grandparent Hitbox Expansion & Stacked Piece Disambiguation
target_tap_up = """  void _handleTapUp(TapUpDetails details) {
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
  }"""

replacement_tap_up = """  void _handleTapUp(TapUpDetails details) {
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
    }

    if (bestMove != null && bestPiece != null) {
      _executeMove(bestMove, bestPiece);
    }
  }"""

assert target_tap_up in content, "target_tap_up not found"
content = content.replace(target_tap_up, replacement_tap_up, 1)

with open(BOARD_FILE, "w", encoding="utf-8") as f:
    f.write(content)

print(f"Successfully fused all board enhancements into {BOARD_FILE}!")
