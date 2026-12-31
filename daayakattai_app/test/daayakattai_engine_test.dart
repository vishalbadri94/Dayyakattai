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
  group('DaayakattaiGame Rules Tests', () {
    test('Frictionless Entry - Pieces cannot deploy without rolling 1', () {
      final mockRand = MockRandom([0, 1]); // rolls 0+1 -> 1 (Dhayam)
      final game = DaayakattaiGame(mode: GameMode.twoPlayer, random: mockRand);

      // Verify starting state
      expect(game.needsRoll, isTrue);
      expect(game.currentPlayer.pieces.every((p) => p.state == PieceState.home), isTrue);

      // Roll non-deploy value (e.g. roll a 2)
      final mockRand2 = MockRandom([0, 2]); // rolls 0+2 -> 2
      final game2 = DaayakattaiGame(mode: GameMode.twoPlayer, random: mockRand2);
      game2.rollDice();
      
      // Get legal moves
      final moves = game2.getLegalMoves();
      // Verify no legal moves exist since all pieces are home and no 1 was rolled
      expect(moves.isEmpty, isTrue);
    });

    test('Consecutive bonus rolls keep rolling with no forfeit', () {
      final mockRand = MockRandom([
        0, 0, // 12 (bonus)
        0, 1, // 1 (bonus)
        2, 3, // 5 (bonus)
        3, 3, // 6 (bonus)
        1, 1, // 2 (ends rolling)
      ]);
      final game = DaayakattaiGame(mode: GameMode.twoPlayer, random: mockRand);

      for (var i = 0; i < 4; i++) {
        game.rollDice();
        expect(game.needsRoll, isTrue);
        expect(game.currentPlayerIndex, equals(0));
      }

      game.rollDice();
      expect(game.needsRoll, isFalse);
      expect(game.currentPlayerIndex, equals(0));
      expect(game.pendingRolls.map((r) => r.value).toList(), [12, 1, 5, 6, 2]);
    });

    test('Pairs (Jodu) Blocking & Stacking - Friendly piece can form Jodu, enemy blocked, 3rd piece blocked', () {
      final mockRand = MockRandom([0, 1]); // 1
      final game = DaayakattaiGame(mode: GameMode.fourPlayerTeams, random: mockRand);

      final p0 = game.players[0];
      final p1 = game.players[1];

      // Outer cell 5 (row 4, col 8) is an unsafe cell
      final targetCoord = Board.outerTrack[5];
      expect(Board.isMalai(targetCoord), isFalse);

      // 1) Setup 1 piece of Player 0 at outerTrack[5] (step 10)
      game.debugSetupPiece(0, 0, PieceState.outer, pathStep: 10);
      expect(p0.pieces[0].outerIndex, equals(5));

      // Friendly piece 1 CAN land on cell 5 to form a Jodu pair!
      expect(game.canLandOn(targetCoord, p0), isTrue);

      // 2) Form the Jodu pair with Piece 1
      game.debugSetupPiece(0, 1, PieceState.outer, pathStep: 10);
      expect(p0.pieces[1].outerIndex, equals(5));

      // Now with 2 friendly pieces, a 3rd piece CANNOT land on cell 5
      expect(game.canLandOn(targetCoord, p0), isFalse);

      // Opponent (Player 1) CANNOT land on cell 5 because it is defended by Jodu
      expect(game.canLandOn(targetCoord, p1), isFalse);
    });

    test('Vettu lock restricts entry to inner track', () {
      final mockRand = MockRandom([0, 1]); // 1
      final game = DaayakattaiGame(mode: GameMode.twoPlayer, random: mockRand);
      final p0 = game.currentPlayer;

      // Deploy and loop piece to the home entrance of the outer track (step 63)
      game.debugSetupPiece(0, 0, PieceState.outer, outerSteps: Board.stepsToHomeEntrance);

      expect(p0.pieces[0].atGate, isTrue);
      expect(p0.pieces[0].hasCompletedLoop, isTrue);

      // Attempt to enter inner path without having made a cut (hasVettu = false)
      final canEnter = p0.hasVettu;
      expect(canEnter, isFalse);
    });

    test('Clockwise outer track - strictly Manhattan distance = 1 and 56 cells', () {
      expect(Board.outerTrack.length, equals(56));

      // Verify every adjacent step is strictly orthogonal Manhattan distance = 1
      for (int i = 0; i < Board.outerTrack.length; i++) {
        final c1 = Board.outerTrack[i];
        final c2 = Board.outerTrack[(i + 1) % Board.outerTrack.length];
        final int dist = (c1.x - c2.x).abs() + (c1.y - c2.y).abs();
        expect(dist, equals(1), reason: 'Transition from $c1 to $c2 must be Manhattan distance 1');
      }

      // Verify start gate indices are spaced by 14 cells clockwise
      expect(Board.startOuterIndices, equals([0, 14, 28, 42]));
    });

    test('Configurable coins per player (4 to 6)', () {
      final game4 = DaayakattaiGame(mode: GameMode.fourPlayer, coinsPerPlayer: 4);
      expect(game4.players.every((p) => p.pieces.length == 4), isTrue);

      final game5 = DaayakattaiGame(mode: GameMode.fourPlayer, coinsPerPlayer: 5);
      expect(game5.players.every((p) => p.pieces.length == 5), isTrue);

      final game6 = DaayakattaiGame(mode: GameMode.fourPlayer, coinsPerPlayer: 6);
      expect(game6.players.every((p) => p.pieces.length == 6), isTrue);
    });

    test('Multi-stage ranking records 1st, 2nd, 3rd, and loser in individual 4-player match', () {
      final game = DaayakattaiGame(mode: GameMode.fourPlayer, coinsPerPlayer: 4);

      // 1. Finish Player 0 pieces using applyMove for the final coin
      for (int i = 0; i < 3; i++) {
        game.debugSetupPiece(0, i, PieceState.finished);
      }
      // Piece 3 is at step 65, player has Vettu, needs 1 to finish at step 66
      game.players[0].hasVettu = true;
      game.debugSetupPiece(0, 3, PieceState.inner, pathStep: 65);
      game.debugSetupGameState(currentPlayerIndex: 0, customRolls: [1]);
      final res0 = game.applyMove(const Move(playerId: 0, pieceId: 3, kind: MoveKind.finish, targetIndex: 66, rollValue: 1));

      expect(game.players[0].allFinished, isTrue);
      expect(game.finishedRankings, equals([0]));
      // Game must NOT be over yet! Players 1, 2, 3 are still active!
      expect(game.isGameOver, isFalse);
      expect(res0.winningTeamId, isNull);

      // 2. Finish Player 2 pieces next
      for (int i = 0; i < 3; i++) {
        game.debugSetupPiece(2, i, PieceState.finished);
      }
      game.players[2].hasVettu = true;
      game.debugSetupPiece(2, 3, PieceState.inner, pathStep: 65);
      game.debugSetupGameState(currentPlayerIndex: 2, customRolls: [1]);
      final res2 = game.applyMove(const Move(playerId: 2, pieceId: 3, kind: MoveKind.finish, targetIndex: 66, rollValue: 1));

      expect(game.players[2].allFinished, isTrue);
      expect(game.finishedRankings, equals([0, 2]));
      expect(game.isGameOver, isFalse);
      expect(res2.winningTeamId, isNull);

      // 3. Finish Player 1 pieces next (leaving only Player 3 as loser)
      for (int i = 0; i < 3; i++) {
        game.debugSetupPiece(1, i, PieceState.finished);
      }
      game.players[1].hasVettu = true;
      game.debugSetupPiece(1, 3, PieceState.inner, pathStep: 65);
      game.debugSetupGameState(currentPlayerIndex: 1, customRolls: [1]);
      final res1 = game.applyMove(const Move(playerId: 1, pieceId: 3, kind: MoveKind.finish, targetIndex: 66, rollValue: 1));

      expect(game.players[1].allFinished, isTrue);
      // When only Player 3 remains, Player 3 is automatically assigned 4th place (loser)!
      expect(game.isGameOver, isTrue);
      expect(game.finishedRankings, equals([0, 2, 1, 3]));
      expect(res1.winningTeamId, equals(0)); // Player 0 won 1st place!
    });
  });
}