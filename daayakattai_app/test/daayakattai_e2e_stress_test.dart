import 'package:flutter_test/flutter_test.dart';
import 'package:daayakattai_app/daayakattai_engine.dart';
import 'dart:math';

// Mock Random generator to force specific rolls for testing
class MockRandom implements Random {
  final List<int> _values;
  int _idx = 0;

  MockRandom(this._values);

  @override
  int nextInt(int max) {
    if (_idx >= _values.length) return 0;
    return _values[_idx++];
  }

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0.0;
}

void main() {
  group('Daayakattai E2E Rules Edge Cases & Stress Tests', () {
    test('Frictionless Entry - Deploy requires exactly 1 (Dhayam)', () {
      final mockRand = MockRandom([0, 1]); // rolls 0+1 -> 1
      final game = DaayakattaiGame(mode: GameMode.twoPlayer, random: mockRand);
      
      expect(game.needsRoll, isTrue);
      game.rollDice();
      
      // Get legal moves - should contain a deploy move
      final moves = game.getLegalMoves();
      expect(moves.isNotEmpty, isTrue);
      expect(moves.any((m) => m.kind == MoveKind.deploy), isTrue);
    });

    test('Vettu Lock - Branching to inner path requires at least one cut (Vettu)', () {
      final mockRand = MockRandom([0, 1]); // 1
      final game = DaayakattaiGame(mode: GameMode.twoPlayer, random: mockRand);
      final p0 = game.currentPlayer;

      // Put a piece at absolute outer index 0 (Player 0 startOuterIndex is 0)
      game.debugSetupPiece(0, 0, PieceState.outer, outerSteps: 0);

      // Verify Player 0 has no Vettu yet
      expect(p0.hasVettu, isFalse);

      // Loop piece to gate (outerSteps = Board.stepsToHomeEntrance)
      game.debugSetupPiece(0, 0, PieceState.outer, outerSteps: Board.stepsToHomeEntrance);
      expect(p0.pieces[0].atGate, isTrue);
      
      // Ensure it cannot move to inner without cut
      final moves = game.getLegalMoves();
      expect(moves.any((m) => m.kind == MoveKind.enterInner), isFalse);
    });

    test('Jodu Blocking - Safe double-occupied cells block opponent landings', () {
      final mockRand = MockRandom([0, 1]); // 1
      final game = DaayakattaiGame(mode: GameMode.fourPlayerTeams, random: mockRand);

      final p0 = game.players[0];
      final p1 = game.players[1];

      // Form a Jodu pair on outer index 5 (Player 0 reaches outerTrack[5] at pathStep 10)
      game.debugSetupPiece(0, 0, PieceState.outer, pathStep: 10);
      game.debugSetupPiece(0, 1, PieceState.outer, pathStep: 10);

      expect(p0.pieces[0].outerIndex, equals(5));
      expect(p0.pieces[1].outerIndex, equals(5));

      // Player 1 reaches outer index 5 at pathStep: 5 + (5 - 14 + 56) % 56 = 52
      game.debugSetupPiece(1, 0, PieceState.outer, pathStep: 52);

      // Verify landing is blocked on unsafe cell by Jodu pair
      final targetCoord = Board.outerTrack[5];
      final canLand = game.canLandOn(targetCoord, p1);
      expect(canLand, isFalse);
    });
  });
}