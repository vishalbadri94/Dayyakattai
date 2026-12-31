import os

TEST_FILE = r"c:\Users\visha\Desktop\Dayyakattai\daayakattai_app\test\daayakattai_motion_rules_test.dart"

correct_test_code = """import 'package:flutter_test/flutter_test.dart';
import 'package:daayakattai_app/daayakattai_engine.dart';

void main() {
  group('Daayakattai Motion & Rules Tests', () {
    test('Deploy generates single waypoint at startOuterIndex', () {
      final game = DaayakattaiGame(mode: GameMode.fourPlayer);
      game.debugAddPendingRoll(1);

      final legalMoves = game.getLegalMoves();
      final deployMove = legalMoves.firstWhere(
        (m) => m.kind == MoveKind.deploy,
      );

      final piece = game.currentPlayer.pieces[deployMove.pieceId];
      final path = game.getMovePath(deployMove, piece, 1);

      expect(path.length, 1);
      expect(path[0], Board.coordinateAt(game.currentPlayer.startOuterIndex));
    });

    test('Outer track move generates N consecutive waypoints', () {
      final game = DaayakattaiGame(mode: GameMode.fourPlayer);
      // Deploy piece first
      game.debugSetupPiece(0, 0, PieceState.outer, outerSteps: 5);

      game.debugAddPendingRoll(5);
      final legalMoves = game.getLegalMoves();
      final outerMove = legalMoves.firstWhere(
        (m) => m.kind == MoveKind.outerMove,
      );

      final piece = game.currentPlayer.pieces[0];
      final path = game.getMovePath(outerMove, piece, 5);

      expect(path.length, 5);
      for (int s = 1; s <= 5; s++) {
        expect(
          path[s - 1],
          Board.coordinateAt((piece.outerIndex + s) % Board.outerLength),
        );
      }
    });

    test('Finish move steps into center (7, 7)', () {
      final game = DaayakattaiGame(mode: GameMode.fourPlayer);
      // Player has vettu and piece on innerPath near finish
      game.players[0].hasVettu = true;
      game.debugSetupPiece(0, 0, PieceState.inner, innerIndex: 5);

      // Roll exact value to finish: targetInner is 6 (finish)
      game.debugAddPendingRoll(1);
      final legalMoves = game.getLegalMoves();
      final finishMove = legalMoves.firstWhere(
        (m) => m.kind == MoveKind.finish,
      );

      final piece = game.currentPlayer.pieces[0];
      final path = game.getMovePath(finishMove, piece, 1);
      expect(path.last, const BoardCoordinate(7, 7));
    });

    test('Roll Bank consumption in arbitrary order', () {
      final game = DaayakattaiGame(mode: GameMode.fourPlayer);
      game.debugAddPendingRoll(1);
      game.debugAddPendingRoll(5);

      // Deploy with roll 1
      final legalMoves = game.getLegalMoves(specificRollValue: 1);
      final deployMove = legalMoves.firstWhere(
        (m) => m.kind == MoveKind.deploy,
      );
      game.applyMove(deployMove, consumedRollValue: 1);

      expect(game.pendingRolls.map((r) => r.value).toList(), [5]);

      // Advance with roll 5
      final outerMoves = game.getLegalMoves(specificRollValue: 5);
      final outerMove = outerMoves.firstWhere(
        (m) => m.kind == MoveKind.outerMove,
      );
      game.applyMove(outerMove, consumedRollValue: 5);

      expect(game.pendingRolls, isEmpty);
    });

    test('Capture (Vettu) grants extra roll and unlocks inner track', () {
      final game = DaayakattaiGame(mode: GameMode.fourPlayer);
      final currentPlayer = game.currentPlayer;
      final opponent = game.players[1];

      // Non-malai coordinate: step 10 on outer track is not a malai
      // Deploy current piece at step 9, opponent piece at step 10
      game.debugSetupPiece(1, 0, PieceState.outer, outerSteps: 10);
      game.debugSetupPiece(0, 0, PieceState.outer, outerSteps: 9);

      game.debugAddPendingRoll(1);
      final legalMoves = game.getLegalMoves(specificRollValue: 1);
      final captureMove = legalMoves.firstWhere(
        (m) => m.kind == MoveKind.outerMove,
      );

      final result = game.applyMove(captureMove, consumedRollValue: 1);

      expect(opponent.pieces[0].state, PieceState.home);
      expect(currentPlayer.hasVettu, isTrue);
      expect(result.cutPieces.isNotEmpty, isTrue);
      expect(game.extraRollGranted, isTrue);
      expect(game.needsRoll, isTrue);
    });
  });
}
"""

with open(TEST_FILE, "w", encoding="utf-8") as f:
    f.write(correct_test_code)

print("Updated test suite.")
