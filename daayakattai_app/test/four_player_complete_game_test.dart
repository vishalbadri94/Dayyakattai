import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:daayakattai_app/daayakattai_engine.dart';
import 'package:daayakattai_app/services/npc_player_service.dart';

void main() {
  test('Team victory ends immediately when all shared team coins finish', () {
    final game = DaayakattaiGame(mode: GameMode.fourPlayerTeams);
    // Players 0 and 2 share Team 0's pool on arm 0.
    expect(identical(game.players[0].pieces, game.players[2].pieces), isTrue);
    game.players[0].hasVettu = true;
    expect(game.players[2].hasVettu, isTrue);
    for (var piece = 0; piece < 3; piece++) {
      game.debugSetupPiece(0, piece, PieceState.finished);
    }
    game.debugSetupPiece(0, 3, PieceState.inner, pathStep: 64);
    game.debugSetupGameState(
        currentPlayerIndex: 2, rollingPhase: false, customRolls: [2]);
    game.applyMove(game.getLegalMoves().single);
    expect(game.isGameOver, isTrue);
    expect(game.winningTeamId, 0);
    expect(game.teams[0].allFinished, isTrue);
    expect(game.players[0].allFinished, isTrue);
    expect(game.players[2].allFinished, isTrue);
    expect(game.players[1].allFinished, isFalse);
  });
  test('A finished player immediately gives up unused banked values', () {
    final game = DaayakattaiGame(mode: GameMode.fourPlayer);
    game.players[0].hasVettu = true;
    for (var piece = 0; piece < 3; piece++) {
      game.debugSetupPiece(0, piece, PieceState.finished);
    }
    game.debugSetupPiece(0, 3, PieceState.inner, pathStep: 64);
    game.debugSetupGameState(rollingPhase: false, customRolls: [2, 3]);
    final result =
        game.applyMove(game.getLegalMoves(specificRollValue: 2).single);
    expect(result.turnEnded, isTrue);
    expect(game.finishedRankings, [0]);
    expect(game.currentPlayerIndex, 1);
    expect(game.needsRoll, isTrue);
    expect(game.pendingRolls, isEmpty);
  });
  for (final mode in [GameMode.fourPlayer, GameMode.fourPlayerTeams]) {
    for (final coins in [4, 6]) {
      for (final seed in [7, 42, 2026, 9011, 31415]) {
        test('${mode.name} finishes a natural $coins-piece game, seed $seed',
            () {
          final game = DaayakattaiGame(
              mode: mode, coinsPerPlayer: coins, random: Random(seed));
          var actions = 0, rolls = 0, moves = 0, cuts = 0, passes = 0;
          final participating = <int>{};
          final clock = Stopwatch()..start();
          while (!game.isGameOver && actions++ < 100000) {
            final previous = game.currentPlayerIndex;
            participating.add(previous);
            expect(game.currentPlayer.allFinished, isFalse);
            if (game.needsRoll) {
              final roll = game.rollDice();
              rolls++;
              expect(game.currentPlayerIndex, previous);
              expect(game.needsRoll, [1, 5, 6, 12].contains(roll.value));
            } else {
              expect(game.hasPendingRolls, isTrue,
                  reason: 'No available action');
              final move =
                  NpcPlayerService.selectMove(game, NpcDifficulty.medium);
              if (move == null) {
                expect(game.getLegalMoves(), isEmpty);
                game.skipCurrentRoll();
                passes++;
              } else {
                final owner = game.currentPlayer;
                final piece = owner.pieces[move.pieceId];
                final oldStep = piece.pathStep;
                final oldState = piece.state;
                final hadVettu = owner.hasVettu;
                final oldBank = game.pendingRolls.length;
                final route = game.getMovePath(move, piece, move.rollValue);
                expect(route, isNotEmpty);
                expect(route.last, owner.fullPath[move.targetIndex]);
                if (move.kind == MoveKind.deploy) expect(move.rollValue, 1);
                if (move.kind == MoveKind.finish) {
                  expect(oldStep + move.rollValue, 66);
                  expect(owner.hasVettu, isTrue);
                }
                final result = game.applyMove(move);
                moves++;
                cuts += result.cutPieces.length;
                expect(piece.pathStep, move.targetIndex);
                if (!game.isGameOver && !owner.allFinished) {
                  expect(game.pendingRolls.length, oldBank - 1);
                }
                if (result.extraRollGranted) {
                  expect(game.currentPlayerIndex, previous);
                  expect(game.needsRoll, isTrue);
                }
                if (oldState != PieceState.home && move.targetIndex < oldStep) {
                  expect(hadVettu, isFalse);
                }
              }
              if (game.currentPlayerIndex != previous) {
                var expected = (previous + 1) % 4;
                while (game.players[expected].allFinished) {
                  expected = (expected + 1) % 4;
                }
                expect(game.currentPlayerIndex, expected);
                expect(game.needsRoll, isTrue);
                expect(game.pendingRolls, isEmpty);
              }
            }
            for (final team in game.teams) {
              expect(team.pieces.length, coins);
            }
            for (final player in game.players) {
              expect(player.pieces.length, coins);
              for (final piece in player.pieces) {
                expect(piece.pathStep, inInclusiveRange(0, 66));
                if (piece.state == PieceState.finished)
                  expect(piece.pathStep, 66);
              }
            }
          }
          clock.stop();
          expect(game.isGameOver, isTrue,
              reason: 'Game stuck after $actions actions');
          expect(participating, {0, 1, 2, 3});
          if (mode.isTeamMode) {
            expect(
                game.players
                    .where((p) => p.teamId == game.winningTeamId)
                    .every((p) => p.allFinished),
                isTrue);
          } else {
            expect(game.finishedRankings.toSet(), {0, 1, 2, 3});
            expect(game.finishedRankings.length, 4);
            expect(game.winningTeamId,
                game.players[game.finishedRankings.first].teamId);
            expect(game.players.where((p) => p.allFinished).length, 3);
          }
          expect(game.needsRoll, isFalse);
          expect(game.pendingRolls, isEmpty);
          expect(game.getLegalMoves(), isEmpty);
          expect(() => game.rollDice(), throwsStateError);
          // ignore: avoid_print
          print(
              'FULL GAME mode=${mode.name} coins=$coins seed=$seed actions=$actions rolls=$rolls moves=$moves cuts=$cuts passes=$passes rankings=${game.finishedRankings} engineMs=${clock.elapsedMilliseconds}');
        });
      }
    }
  }
}
