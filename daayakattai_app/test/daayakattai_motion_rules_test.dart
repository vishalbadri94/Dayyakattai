import 'package:flutter_test/flutter_test.dart';
import 'package:daayakattai_app/daayakattai_engine.dart';

void main() {
  group('Daayakattai Motion & Rules Tests', () {
    test('Deploy generates single waypoint at startGate', () {
      final game = DaayakattaiGame(mode: GameMode.fourPlayer);
      game.debugAddPendingRoll(1);

      final legalMoves = game.getLegalMoves();
      final deployMove = legalMoves.firstWhere(
        (m) => m.kind == MoveKind.deploy,
      );

      final piece = game.currentPlayer.pieces[deployMove.pieceId];
      final path = game.getMovePath(deployMove, piece, 1);

      expect(path.length, 1);
      expect(path[0], game.currentPlayer.startGateCoordinate);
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

    test('Finish move steps into start/end gate (5, 7)', () {
      final game = DaayakattaiGame(mode: GameMode.fourPlayer);
      // Player has vettu and piece on return runway at step 65 (1 step away from finish at step 66)
      game.players[0].hasVettu = true;
      game.debugSetupPiece(0, 0, PieceState.inner, pathStep: 65);

      // Roll exact value to finish: target is step 66 (start/end gate)
      game.debugAddPendingRoll(1);
      final legalMoves = game.getLegalMoves();
      final finishMove = legalMoves.firstWhere(
        (m) => m.kind == MoveKind.finish,
      );

      final piece = game.currentPlayer.pieces[0];
      final path = game.getMovePath(finishMove, piece, 1);
      expect(path.last, const BoardCoordinate(5, 7));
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

      // Index 6 is a non-malai outer cell.
      // Player 0 (start 0): 0 + 5 = 5 -> lands on 6 with roll 1
      // Player 1 (start 14): (6 - 14 + 56) % 56 = 48 -> lands on 6
      game.debugSetupPiece(1, 0, PieceState.outer, outerSteps: (6 - opponent.startOuterIndex + Board.outerLength) % Board.outerLength);
      game.debugSetupPiece(0, 0, PieceState.outer, outerSteps: 5);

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

    test('Only a roll of 1 (Dhayam) can bring a coin out', () {
      for (final value in [2, 3, 4, 5, 6, 12]) {
        final game = DaayakattaiGame(mode: GameMode.fourPlayer);
        game.debugAddPendingRoll(value);
        final legalMoves = game.getLegalMoves(specificRollValue: value);
        expect(legalMoves.any((m) => m.kind == MoveKind.deploy), isFalse,
            reason: 'roll $value must not deploy');
      }

      final game = DaayakattaiGame(mode: GameMode.fourPlayer);
      game.debugAddPendingRoll(1);
      final legalMoves = game.getLegalMoves(specificRollValue: 1);
      expect(legalMoves.any((m) => m.kind == MoveKind.deploy), isTrue);
    });
  });
}

