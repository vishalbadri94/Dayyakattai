import 'dart:math';

import '../daayakattai_engine.dart';

/// Difficulty levels for the NPC player.
enum NpcDifficulty { easy, medium, hard }

/// AI/NPC player engine for Daayakattai.
///
/// Provides move selection at three difficulty levels and a full turn-playing
/// loop with animation-friendly delays.
class NpcPlayerService {
  static final Random _random = Random();

  // ---------------------------------------------------------------------------
  // Public API
  // ---------------------------------------------------------------------------

  /// Select the best move for the current player given the [difficulty].
  /// Returns `null` when no legal moves are available (caller should skip).
  static Move? selectMove(DaayakattaiGame game, NpcDifficulty difficulty) {
    final moves = game.getLegalMoves();
    if (moves.isEmpty) return null;

    switch (difficulty) {
      case NpcDifficulty.easy:
        return _selectEasy(moves);
      case NpcDifficulty.medium:
        return _selectMedium(game, moves);
      case NpcDifficulty.hard:
        return _selectHard(game, moves);
    }
  }

  /// Play one full NPC turn: roll dice, select and apply moves for each
  /// pending roll, handling bonus rolls automatically.
  ///
  /// Callbacks fire between actions so the UI can animate:
  /// - [onRoll] after each dice roll
  /// - [onMove] after each move is applied
  /// - [onSkip] when a roll is skipped (no legal moves)
  ///
  /// [rollDelay] and [moveDelay] control the pause before each action.
  static Future<void> playTurn(
    DaayakattaiGame game,
    NpcDifficulty difficulty, {
    void Function(DiceRoll)? onRoll,
    void Function(Move)? onMove,
    void Function()? onSkip,
    Duration rollDelay = const Duration(milliseconds: 600),
    Duration moveDelay = const Duration(milliseconds: 400),
  }) async {
    final npcPlayerId = game.currentPlayer.id;

    while (!game.isGameOver && game.currentPlayer.id == npcPlayerId) {
      // --- Rolling phase ---
      if (game.needsRoll) {
        await Future.delayed(rollDelay);
        final roll = game.rollDice();
        onRoll?.call(roll);
        continue;
      }

      // --- Move phase ---
      if (game.hasPendingRolls) {
        await Future.delayed(moveDelay);
        final move = selectMove(game, difficulty);

        if (move == null) {
          game.skipCurrentRoll();
          onSkip?.call();
          continue;
        }

        game.applyMove(move);
        onMove?.call(move);
        // After a capture the engine grants an extra roll and sets
        // needsRoll = true, so the loop naturally re-enters rolling.
        continue;
      }

      // Nothing left to roll or move — turn is over.
      break;
    }
  }

  // ---------------------------------------------------------------------------
  // Easy — pure random
  // ---------------------------------------------------------------------------

  static Move _selectEasy(List<Move> moves) {
    return moves[_random.nextInt(moves.length)];
  }

  // ---------------------------------------------------------------------------
  // Medium — simple heuristic priorities
  // ---------------------------------------------------------------------------

  static Move _selectMedium(DaayakattaiGame game, List<Move> moves) {
    final player = game.currentPlayer;

    Move? finishMove;
    Move? captureMove;
    Move? deployMove;
    Move? bestAdvance;
    int bestAdvanceStep = -1;

    for (final move in moves) {
      // 1. Finish a piece (highest priority)
      if (move.kind == MoveKind.finish) {
        finishMove ??= move;
        continue;
      }

      // 2. Capture an enemy piece (Vettu)
      if (captureMove == null && _wouldCapture(game, player, move)) {
        captureMove = move;
        continue;
      }

      // 3. Deploy a new piece onto the board
      if (move.kind == MoveKind.deploy) {
        deployMove ??= move;
        continue;
      }

      // 4. Advance — prefer whichever piece is closest to finishing,
      //    with a mild preference for landing on a Malai (safe) cell.
      final isSafe = Board.isMalai(player.fullPath[move.targetIndex]);
      if (move.targetIndex > bestAdvanceStep ||
          (move.targetIndex == bestAdvanceStep && isSafe)) {
        bestAdvanceStep = move.targetIndex;
        bestAdvance = move;
      }
    }

    return finishMove ?? captureMove ?? deployMove ?? bestAdvance ?? moves.first;
  }

  // ---------------------------------------------------------------------------
  // Hard — weighted scoring
  // ---------------------------------------------------------------------------

  static Move _selectHard(DaayakattaiGame game, List<Move> moves) {
    final player = game.currentPlayer;
    double bestScore = double.negativeInfinity;
    Move bestMove = moves.first;

    for (final move in moves) {
      final score = _scoreMove(game, player, move);
      if (score > bestScore) {
        bestScore = score;
        bestMove = move;
      }
    }

    return bestMove;
  }

  /// Compute a numeric score for [move]. Higher is better.
  static double _scoreMove(DaayakattaiGame game, Player player, Move move) {
    double score = 0;

    // --- Finish (highest value) ---
    if (move.kind == MoveKind.finish) {
      score += 1000;
      final unfinished = player.pieces
          .where((p) => p.state != PieceState.finished)
          .length;
      // Extra urgency when only a couple of pieces remain.
      if (unfinished <= 2) score += 500;
      return score;
    }

    // --- Capture (Vettu) ---
    final isCapture = _wouldCapture(game, player, move);
    if (isCapture) {
      score += 500;
      // First capture unlocks the inner track — very valuable.
      if (!player.hasVettu) score += 300;
    }

    // --- Deploy ---
    if (move.kind == MoveKind.deploy) {
      final piecesOnBoard = player.pieces
          .where((p) =>
              p.state == PieceState.outer || p.state == PieceState.inner)
          .length;
      // More valuable when few pieces are out.
      score += piecesOnBoard == 0 ? 400 : (piecesOnBoard == 1 ? 200 : 100);
      return score;
    }

    // --- Progress ---
    final piece = player.pieces[move.pieceId];
    final progressGain =
        (move.targetIndex - piece.pathStep) / Board.totalPathLength;
    score += progressGain * 100;

    // Bonus for entering or advancing on the inner (return) track.
    if (move.targetIndex > Board.stepsToHomeEntrance) {
      score += 150;
    }

    // --- Jodu formation (pair defense) ---
    final targetCoord = player.fullPath[move.targetIndex];
    if (_wouldFormJodu(game, player, move, targetCoord)) {
      score += 200;
    }

    // --- Safety ---
    if (Board.isMalai(targetCoord)) {
      score += 50;
    } else if (move.targetIndex <= Board.stepsToHomeEntrance) {
      // Risk: count enemies that could reach us on the outer track.
      final threats = _countNearbyEnemies(game, player, targetCoord);
      score -= threats * 80;
    }

    // Mild penalty for leaving a safe cell.
    final currentCoord = piece.coordinate;
    if (currentCoord != null && Board.isMalai(currentCoord)) {
      score -= 20;
    }

    return score;
  }

  // ---------------------------------------------------------------------------
  // Utility helpers
  // ---------------------------------------------------------------------------

  /// Would [move] capture an enemy piece?
  static bool _wouldCapture(DaayakattaiGame game, Player mover, Move move) {
    // Deploys land on the start gate (Malai) — no capture possible.
    if (move.kind == MoveKind.deploy) return false;

    final targetCoord = mover.fullPath[move.targetIndex];
    if (Board.isMalai(targetCoord)) return false;

    for (final otherTeam in game.teams) {
      if (otherTeam.teamId == mover.teamId) continue;
      for (final piece in otherTeam.pieces) {
        if (piece.state != PieceState.home &&
            piece.state != PieceState.finished &&
            piece.coordinate == targetCoord) {
          return true;
        }
      }
    }
    return false;
  }

  /// Would landing at [targetCoord] pair up with a friendly piece (Jodu)?
  static bool _wouldFormJodu(
    DaayakattaiGame game,
    Player mover,
    Move move,
    BoardCoordinate targetCoord,
  ) {
    for (final allyTeam in game.teams) {
      if (allyTeam.teamId != mover.teamId) continue;
      for (final piece in allyTeam.pieces) {
        if (allyTeam.teamId == mover.teamId && piece.id == move.pieceId) {
          continue;
        }
        if (piece.state != PieceState.home &&
            piece.state != PieceState.finished &&
            piece.coordinate == targetCoord) {
          return true;
        }
      }
    }
    return false;
  }

  /// Count enemy pieces whose next roll could reach [targetCoord] on the
  /// shared outer perimeter (within 12 steps, the maximum dice value).
  static int _countNearbyEnemies(
    DaayakattaiGame game,
    Player mover,
    BoardCoordinate targetCoord,
  ) {
    final targetIdx = Board.outerIndexAt(targetCoord);
    if (targetIdx == null) return 0; // Not on the shared outer track.

    int threats = 0;
    for (final enemyTeam in game.teams) {
      if (enemyTeam.teamId == mover.teamId) continue;
      for (final piece in enemyTeam.pieces) {
        if (piece.state != PieceState.outer) continue;
        final coord = piece.coordinate;
        if (coord == null) continue;
        final idx = Board.outerIndexAt(coord);
        if (idx == null) continue;

        // How many outer-track steps ahead of the enemy is our target?
        final gap = (targetIdx - idx + Board.outerLength) % Board.outerLength;
        if (gap >= 1 && gap <= 12) threats++;
      }
    }
    return threats;
  }
}
