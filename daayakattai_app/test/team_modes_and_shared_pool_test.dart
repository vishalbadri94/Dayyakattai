import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:daayakattai_app/daayakattai_engine.dart';
import 'package:daayakattai_app/services/npc_player_service.dart';

void main() {
  group('GameMode enum metadata', () {
    test('all 12 GameMode values have correct metadata', () {
      expect(GameMode.values.length, 12);

      const Map<GameMode, List<Object>> expected = {
        GameMode.twoPlayer: [2, 2, 1, false, [0, 2]],
        GameMode.threePlayer: [3, 3, 1, false, [0, 1, 2]],
        GameMode.fourPlayer: [4, 4, 1, false, [0, 1, 2, 3]],
        GameMode.fourPlayerTeams: [4, 2, 2, true, [0, 2]],
        GameMode.sixPlayerTeams: [6, 3, 2, true, [0, 1, 2]],
        GameMode.sixPlayerTwoTeams: [6, 2, 3, true, [0, 2]],
        GameMode.eightPlayerTeams: [8, 4, 2, true, [0, 1, 2, 3]],
        GameMode.eightPlayerTwoTeams: [8, 2, 4, true, [0, 2]],
        GameMode.ninePlayerTeams: [9, 3, 3, true, [0, 1, 2]],
        GameMode.tenPlayerTeams: [10, 2, 5, true, [0, 2]],
        GameMode.twelvePlayerTeams: [12, 4, 3, true, [0, 1, 2, 3]],
        GameMode.twelvePlayerThreeTeams: [12, 3, 4, true, [0, 1, 2]],
      };

      for (final mode in GameMode.values) {
        final exp = expected[mode]!;
        expect(mode.playerCount, exp[0], reason: '$mode playerCount');
        expect(mode.teamCount, exp[1], reason: '$mode teamCount');
        expect(mode.playersPerTeam, exp[2], reason: '$mode playersPerTeam');
        expect(mode.isTeamMode, exp[3], reason: '$mode isTeamMode');
        expect(mode.teamArms, exp[4], reason: '$mode teamArms');
      }
    });

    test('modesForPlayerCount matches supported counts', () {
      expect(GameModeX.supportedPlayerCounts, [2, 3, 4, 6, 8, 9, 10, 12]);

      expect(GameModeX.modesForPlayerCount(2), [GameMode.twoPlayer]);
      expect(GameModeX.modesForPlayerCount(3), [GameMode.threePlayer]);
      expect(
        GameModeX.modesForPlayerCount(4),
        [GameMode.fourPlayer, GameMode.fourPlayerTeams],
      );
      expect(
        GameModeX.modesForPlayerCount(6),
        [GameMode.sixPlayerTeams, GameMode.sixPlayerTwoTeams],
      );
      expect(
        GameModeX.modesForPlayerCount(8),
        [GameMode.eightPlayerTeams, GameMode.eightPlayerTwoTeams],
      );
      expect(GameModeX.modesForPlayerCount(9), [GameMode.ninePlayerTeams]);
      expect(GameModeX.modesForPlayerCount(10), [GameMode.tenPlayerTeams]);
      expect(
        GameModeX.modesForPlayerCount(12),
        [GameMode.twelvePlayerTeams, GameMode.twelvePlayerThreeTeams],
      );
    });
  });

  group('Shared team pool', () {
    test('team.pieces is identical to each teammate player.pieces', () {
      for (final coinsPerTeam in [4, 6]) {
        final game = DaayakattaiGame(
          mode: GameMode.fourPlayerTeams,
          coinsPerTeam: coinsPerTeam,
          random: Random(1),
        );

        expect(game.coinsPerTeam, coinsPerTeam);
        expect(game.teams.length, 2);
        expect(game.teams[0].pieces.length, coinsPerTeam);
        expect(game.teams[1].pieces.length, coinsPerTeam);

        // Player 0 and Player 2 share Team 0; Player 1 and Player 3 share Team 1.
        expect(identical(game.teams[0].pieces, game.players[0].pieces), isTrue);
        expect(identical(game.teams[0].pieces, game.players[2].pieces), isTrue);
        expect(identical(game.players[0].pieces, game.players[2].pieces), isTrue);
        expect(identical(game.teams[1].pieces, game.players[1].pieces), isTrue);
        expect(identical(game.teams[1].pieces, game.players[3].pieces), isTrue);
        expect(identical(game.players[1].pieces, game.players[3].pieces), isTrue);
      }
    });
  });

  group('Teammate shared movement', () {
    test('teammate B can move a piece deployed by teammate A', () {
      final game = DaayakattaiGame(
        mode: GameMode.fourPlayerTeams,
        coinsPerTeam: 4,
        random: Random(7),
      );

      // Player 0 deploys piece 0 onto its start gate.
      game.debugSetupPiece(0, 0, PieceState.outer, pathStep: 0);

      // Player 2 (same team, Team 0) rolls a 3 and moves shared piece 0.
      game.debugSetupGameState(
        currentPlayerIndex: 2,
        rollingPhase: false,
        customRolls: [3],
      );
      final moves = game.getLegalMoves(specificRollValue: 3);
      final move = moves.singleWhere((m) => m.pieceId == 0);
      game.applyMove(move);

      expect(game.teams[0].pieces[0].pathStep, 3);
      expect(game.players[0].pieces[0].pathStep, 3);
      expect(game.players[2].pieces[0].pathStep, 3);
    });
  });

  group('Shared Vettu', () {
    test('capturing with player 0 sets team.hasVettu and player 2.hasVettu', () {
      final game = DaayakattaiGame(
        mode: GameMode.fourPlayerTeams,
        coinsPerTeam: 4,
        random: Random(3),
      );

      // Place Team 0 piece 0 at step 10, and find a non-Malai cell 4 steps ahead.
      game.debugSetupPiece(0, 0, PieceState.outer, pathStep: 10);
      final targetCoord = game.players[0].fullPath[14];
      final oppStep = game.players[1].fullPath.indexOf(targetCoord);
      expect(oppStep, greaterThanOrEqualTo(0));
      expect(Board.isMalai(targetCoord), isFalse);
      game.debugSetupPiece(1, 0, PieceState.outer, pathStep: oppStep);

      game.debugSetupGameState(
        currentPlayerIndex: 0,
        rollingPhase: false,
        customRolls: [4],
      );
      final result = game.applyMove(
        game.getLegalMoves().singleWhere((m) => m.pieceId == 0),
      );

      expect(result.cutPieces.length, 1);
      expect(result.extraRollGranted, isTrue);
      expect(game.teams[0].hasVettu, isTrue);
      expect(game.players[0].hasVettu, isTrue);
      expect(game.players[2].hasVettu, isTrue,
          reason: 'Teammate must share Vettu state');
    });
  });

  group('Single opponent piece capture', () {
    test('single opponent piece on a 2-player team can be captured', () {
      final game = DaayakattaiGame(
        mode: GameMode.fourPlayerTeams,
        coinsPerTeam: 4,
        random: Random(11),
      );

      // Even though Team 1 has 2 players, a single piece on a non-Malai cell
      // is NOT a Jodu pair and must be landable & capturable.
      final targetCoord = game.players[0].fullPath[14];
      final oppStep = game.players[1].fullPath.indexOf(targetCoord);
      expect(Board.isMalai(targetCoord), isFalse);
      game.debugSetupPiece(1, 0, PieceState.outer, pathStep: oppStep);
      game.debugSetupPiece(0, 0, PieceState.outer, pathStep: 10);

      expect(game.canLandOn(targetCoord, game.players[0]), isTrue);

      game.debugSetupGameState(
        currentPlayerIndex: 0,
        rollingPhase: false,
        customRolls: [4],
      );
      final result = game.applyMove(
        game.getLegalMoves().singleWhere((m) => m.pieceId == 0),
      );
      expect(result.cutPieces.length, 1);
      expect(game.teams[1].pieces[0].state, PieceState.home);
    });
  });

  group('Turn order', () {
    test('clockwise interleaved turn order skips finished teams', () {
      final game = DaayakattaiGame(
        mode: GameMode.sixPlayerTeams,
        coinsPerTeam: 4,
        random: Random(5),
      );

      // Team 1 (players 1 and 4) finishes all shared pieces.
      for (var piece = 0; piece < 4; piece++) {
        game.debugSetupPiece(1, piece, PieceState.finished);
      }

      final visited = <int>[game.currentPlayerIndex];
      for (var i = 0; i < 6; i++) {
        game.debugSetupGameState(rollingPhase: false, customRolls: [2]);
        game.skipCurrentRoll();
        visited.add(game.currentPlayerIndex);
      }

      expect(visited.contains(1), isFalse);
      expect(visited.contains(4), isFalse);
      // Remaining players cycle clockwise: 0 -> 2 -> 3 -> 5 -> 0
      expect(visited, [0, 2, 3, 5, 0, 2, 3]);
    });
  });

  group('Team victory', () {
    test('team victory triggers immediately when all shared coins finish', () {
      final game = DaayakattaiGame(
        mode: GameMode.fourPlayerTeams,
        coinsPerTeam: 4,
        random: Random(9),
      );

      game.teams[0].hasVettu = true;
      for (var piece = 0; piece < 3; piece++) {
        game.debugSetupPiece(0, piece, PieceState.finished);
      }
      game.debugSetupPiece(0, 3, PieceState.inner, pathStep: 64);
      game.debugSetupGameState(
        currentPlayerIndex: 2,
        rollingPhase: false,
        customRolls: [2],
      );

      final result = game.applyMove(game.getLegalMoves().single);
      expect(result.turnEnded, isTrue);
      expect(game.isGameOver, isTrue);
      expect(game.winningTeamId, 0);
      expect(game.teams[0].allFinished, isTrue);
    });
  });

  group('Natural seeded games finish cleanly', () {
    const modes = <GameMode>[
      GameMode.twoPlayer,
      GameMode.threePlayer,
      GameMode.sixPlayerTeams,
      GameMode.sixPlayerTwoTeams,
      GameMode.eightPlayerTeams,
      GameMode.eightPlayerTwoTeams,
      GameMode.ninePlayerTeams,
      GameMode.tenPlayerTeams,
      GameMode.twelvePlayerTeams,
      GameMode.twelvePlayerThreeTeams,
    ];

    for (final mode in modes) {
      test('${mode.name} finishes cleanly with coinsPerTeam 4', () {
        final game = DaayakattaiGame(
          mode: mode,
          coinsPerTeam: 4,
          random: Random(42),
        );

        int safety = 0;
        while (!game.isGameOver && safety < 200000) {
          if (game.needsRoll) {
            game.rollDice();
          } else {
            final move = NpcPlayerService.selectMove(game, NpcDifficulty.medium);
            if (move == null) {
              game.skipCurrentRoll();
            } else {
              game.applyMove(move);
            }
          }
          safety++;
        }

        expect(game.isGameOver, isTrue,
            reason: '${mode.name} did not finish within safety limit');
        expect(game.winningTeamId, isNotNull,
            reason: '${mode.name} must have a winning team');
        expect(game.teams.length, mode.teamCount);
        for (final team in game.teams) {
          expect(team.pieces.length, 4,
              reason: '${mode.name} team must have 4 shared pieces');
        }
      });
    }
  });
}
