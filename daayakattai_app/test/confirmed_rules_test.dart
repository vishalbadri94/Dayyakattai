import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:daayakattai_app/daayakattai_engine.dart';

class _RollSequence implements Random {
  _RollSequence(this.values);
  final List<int> values;
  int index = 0;
  @override
  int nextInt(int max) => values[index++];
  @override
  bool nextBool() => false;
  @override
  double nextDouble() => 0;
}

void main() {
  test('Only 1 can bring a piece out for both supported piece counts', () {
    for (final count in [4, 6]) {
      for (final value in [1, 2, 3, 4, 5, 6, 12]) {
        final game =
            DaayakattaiGame(mode: GameMode.fourPlayer, coinsPerPlayer: count);
        game.debugSetupGameState(currentPlayerIndex: 0, customRolls: [value]);
        final deploys =
            game.getLegalMoves().where((m) => m.kind == MoveKind.deploy);
        expect(deploys.length, value == 1 ? count : 0,
            reason: '$count pieces; roll $value');
      }
    }
  });

  test('Forty consecutive bonuses have no limit or forfeit', () {
    final sequence = <int>[];
    for (int i = 0; i < 10; i++) {
      sequence.addAll([0, 1, 2, 3, 3, 3, 0, 0]); // 1,5,6,12
    }
    sequence.addAll([1, 1]); // 2 ends rolling
    final game = DaayakattaiGame(random: _RollSequence(sequence));
    for (int i = 0; i < 40; i++) {
      expect(game.rollDice().grantsExtra, isTrue);
      expect(game.needsRoll, isTrue);
      expect(game.currentPlayerIndex, 0);
    }
    expect(game.rollDice().value, 2);
    expect(game.needsRoll, isFalse);
    expect(game.pendingRolls.length, 41);
    expect(game.currentPlayerIndex, 0);
  });

  test('Every arm traverses the outer loop in the same forward direction', () {
    for (int arm = 0; arm < 4; arm++) {
      final path = Board.playerFullPaths[arm];
      expect(path.length, 67);
      for (int step = 1; step <= Board.outerLength; step++) {
        expect(path[5 + step],
            Board.outerTrack[(arm * 14 + step) % Board.outerLength]);
      }
    }
  });
}
