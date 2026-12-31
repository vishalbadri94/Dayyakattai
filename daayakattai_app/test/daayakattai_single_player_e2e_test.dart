import 'package:flutter_test/flutter_test.dart';
import 'package:daayakattai_app/daayakattai_engine.dart';
import 'package:daayakattai_app/services/npc_player_service.dart';

void main() {
  group('Daayakattai Single Player E2E Simulation (Human + 3 NPCs)', () {
    test('Simulate 100 complete turns with Human + 3 NPCs without any errors', () {
      final game = DaayakattaiGame(
        mode: GameMode.fourPlayer,
        coinsPerPlayer: 4,
      );

      // Player 0 is Human, Players 1, 2, 3 are NPCs
      const npcDifficulties = {
        1: NpcDifficulty.easy,
        2: NpcDifficulty.medium,
        3: NpcDifficulty.hard,
      };

      int totalTurnsCompleted = 0;
      int totalRolls = 0;
      int totalMovesApplied = 0;
      int totalSkips = 0;
      int totalCuts = 0;

      // Run simulation for up to 100 turn cycles or game over
      for (int cycle = 0; cycle < 100 && !game.isGameOver; cycle++) {
        final currentPid = game.currentPlayerIndex;
        final isNpc = npcDifficulties.containsKey(currentPid);

        // 1. Roll phase
        while (game.needsRoll && !game.isGameOver) {
          final roll = game.rollDice();
          totalRolls++;
          expect(roll.value, isIn([1, 2, 3, 4, 5, 6, 12]));
        }

        // 2. Move phase
        while (game.hasPendingRolls && !game.isGameOver) {
          final difficulty = isNpc ? npcDifficulties[currentPid]! : NpcDifficulty.medium;
          final move = NpcPlayerService.selectMove(game, difficulty);

          if (move != null) {
            final rollUsed = move.rollValue > 0 ? move.rollValue : game.pendingRolls.first.value;
            final waypoints = game.getMovePath(move, game.currentPlayer.pieces[move.pieceId], rollUsed);
            expect(waypoints, isNotEmpty);

            final result = game.applyMove(move, consumedRollValue: rollUsed);
            totalMovesApplied++;

            if (result.cutPieces.isNotEmpty) {
              totalCuts += result.cutPieces.length;
              // Cut grants extra roll
              while (game.needsRoll && !game.isGameOver) {
                game.rollDice();
                totalRolls++;
              }
            }
          } else {
            // No legal moves: skip roll
            game.skipCurrentRoll();
            totalSkips++;
          }
        }

        totalTurnsCompleted++;
      }

      print('Single Player E2E Simulation Results:');
      print('  Turns Completed: $totalTurnsCompleted');
      print('  Total Rolls: $totalRolls');
      print('  Moves Applied: $totalMovesApplied');
      print('  Skips: $totalSkips');
      print('  Cuts Made: $totalCuts');
      print('  Finished Rankings: ${game.finishedRankings}');

      expect(totalTurnsCompleted, greaterThan(0));
      expect(totalRolls, greaterThan(0));
      expect(totalMovesApplied + totalSkips, greaterThan(0));
    });

    test('Single player friction and bonus rules verification', () {
      final game = DaayakattaiGame(mode: GameMode.fourPlayer, coinsPerPlayer: 4);

      // Human turn starts
      expect(game.currentPlayerIndex, equals(0));
      expect(game.needsRoll, isTrue);

      // Force roll 1 (Dhayam)
      game.debugAddPendingRoll(1);
      expect(game.hasPendingRolls, isTrue);

      // Legal moves must contain deploy
      final moves = game.getLegalMoves(specificRollValue: 1);
      expect(moves.any((m) => m.kind == MoveKind.deploy), isTrue);

      // Deploy piece 0
      final deployMove = moves.firstWhere((m) => m.kind == MoveKind.deploy);
      final result = game.applyMove(deployMove, consumedRollValue: 1);
      expect(game.players[0].pieces[0].state, equals(PieceState.outer));

      // Turn ends because no extra rolls remain
      expect(result.turnEnded, isTrue);
      // Turn advances to Player 1 (NPC)
      expect(game.currentPlayerIndex, equals(1));
    });
  });
}
