import 'package:flutter_test/flutter_test.dart';
import 'package:daayakattai_app/daayakattai_engine.dart';

DaayakattaiGame nearFinish(List<int> rolls) {
  final game = DaayakattaiGame(mode: GameMode.fourPlayer);
  game.players[0].hasVettu = true;
  game.debugSetupPiece(0, 0, PieceState.inner, pathStep: 64);
  game.debugSetupGameState(
      currentPlayerIndex: 0, rollingPhase: false, customRolls: rolls);
  return game;
}

void main() {
  test('A piece needing 2 finishes on 2 and is not selectable on 3', () {
    final exact = nearFinish([2]);
    final move = exact.getLegalMoves().singleWhere((m) => m.pieceId == 0);
    expect(move.kind, MoveKind.finish);
    expect(move.targetIndex, 66);

    final overshoot = nearFinish([3]);
    expect(overshoot.getLegalMoves().where((m) => m.pieceId == 0), isEmpty);
    expect(
        () => overshoot.applyMove(const Move(
            playerId: 0,
            pieceId: 0,
            kind: MoveKind.finish,
            targetIndex: 67,
            rollValue: 3)),
        throwsArgumentError);
    expect(overshoot.players[0].pieces[0].pathStep, 64);
  });

  test(
      'An overshooting piece does not hide another piece that can use the roll',
      () {
    final game = nearFinish([3]);
    game.debugSetupPiece(0, 1, PieceState.outer, pathStep: 10);
    final movablePieces = game.getLegalMoves().map((m) => m.pieceId).toSet();
    expect(movablePieces, {1});
  });

  test('Legal-piece selection changes with the selected banked roll', () {
    final game = nearFinish([2, 3]);
    game.debugSetupPiece(0, 1, PieceState.outer, pathStep: 10);
    expect(game.getLegalMoves(specificRollValue: 2).any((m) => m.pieceId == 0),
        isTrue);
    expect(game.getLegalMoves(specificRollValue: 3).any((m) => m.pieceId == 0),
        isFalse);
    expect(game.getLegalMoves(specificRollValue: 3).any((m) => m.pieceId == 1),
        isTrue);
  });
}
