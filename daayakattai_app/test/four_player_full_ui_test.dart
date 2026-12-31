import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daayakattai_app/daayakattai_board.dart';
import 'package:daayakattai_app/daayakattai_engine.dart';
import 'package:daayakattai_app/services/npc_player_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final saved = <String, String>{};
  setUp(() {
    saved.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
            (call) async {
      final args = Map<String, dynamic>.from(call.arguments as Map);
      if (call.method == 'read') {
        if (args['key'] == 'daayakattai_sound' ||
            args['key'] == 'daayakattai_voice') return 'false';
        return saved[args['key']];
      }
      if (call.method == 'write') saved[args['key']] = args['value'];
      return null;
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('flutter_tts'), (_) async => 1);
  });

  for (final mode in [GameMode.fourPlayer, GameMode.fourPlayerTeams]) {
    for (final coins in [4, 6]) {
      testWidgets('Start to victory through ${mode.name} UI, $coins pieces',
          (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        await tester.pumpWidget(MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: Scaffold(
                body: DaayakattaiBoard(
                    initialMode: mode,
                    coinsPerPlayer: coins,
                    random: Random(2026)))));
        await tester.pumpAndSettle();
        final canvas = find.byWidgetPredicate(
            (w) => w is CustomPaint && w.painter is DaayakattaiBoardPainter);
        DaayakattaiBoardPainter painter() =>
            tester.widget<CustomPaint>(canvas).painter!
                as DaayakattaiBoardPainter;
        final game = painter().game;
        var actions = 0, rolls = 0, moves = 0, passes = 0;
        final actualRolls = <int, int>{};
        final actualOnes = <int, int>{};
        final actualTwelves = <int, int>{};
        final actualCuts = <int, int>{};
        final observedTurns = <int>{};
        while (!game.isGameOver && actions++ < 4000) {
          final player = game.currentPlayer;
          observedTurns.add(player.id);
          expect(find.byKey(const ValueKey('current-turn-banner')), findsNothing,
              reason: 'Permanent top turn banner must stay removed');
          final activeHomeText = find.descendant(
              of: find.byKey(ValueKey('home-name-${player.armIndex % 4}')),
              matching: find.byType(Text));
          expect(
              tester.widgetList<Text>(activeHomeText).any(
                  (t) => (t.data ?? '').contains('Player ${player.id + 1}')),
              isTrue,
              reason:
                  'Active home nameplate must name the actual current player at action $actions');
          expect(painter().activeArm, player.armIndex % 4,
              reason:
                  'Painter must track the current active arm at action $actions');
          for (final arm in game.teams.map((t) => t.armIndex % 4)) {
            final home = tester
                .widget<Container>(find.byKey(ValueKey('home-name-$arm')));
            final decoration = home.decoration! as BoxDecoration;
            expect(decoration.boxShadow?.isNotEmpty ?? false,
                arm == player.armIndex % 4,
                reason: 'Exactly the current home must glow');
          }
          expect(player.allFinished, isFalse);
          if (game.needsRoll) {
            final button = find.byKey(const ValueKey('roll-button'));
            expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
            await tester.ensureVisible(button);
            final bankBefore = game.pendingRolls.length;
            await tester.tap(button);
            await tester.pump();
            expect(game.pendingRolls.length, bankBefore + 1,
                reason: 'Roll tap must be received');
            expect(painter().validPieceKeys, isEmpty);
            await tester.pump(const Duration(milliseconds: 1340));
            rolls++;
            actualRolls.update(player.id, (n) => n + 1, ifAbsent: () => 1);
            final value = game.pendingRolls.last.value;
            if (value == 1)
              actualOnes.update(player.id, (n) => n + 1, ifAbsent: () => 1);
            if (value == 12)
              actualTwelves.update(player.id, (n) => n + 1, ifAbsent: () => 1);
          } else if (game.getLegalMoves().isEmpty) {
            final previous = game.currentPlayerIndex;
            await tester.pump(const Duration(milliseconds: 1700));
            expect(game.currentPlayerIndex, isNot(previous),
                reason: 'Unusable bank should advance');
            passes++;
          } else {
            final move =
                NpcPlayerService.selectMove(game, NpcDifficulty.medium)!;
            final bank =
                find.widgetWithText(OutlinedButton, '${move.rollValue}').first;
            await tester.ensureVisible(bank);
            await tester.tap(bank);
            await tester.pump();
            final expected = game
                .getLegalMoves(specificRollValue: move.rollValue)
                .map((m) => '${m.playerId}-${m.pieceId}')
                .toSet();
            expect(painter().validPieceKeys, expected,
                reason: 'Highlight exactly legal pieces');
            final piece = player.pieces[move.pieceId];
            final before = piece.pathStep;
            final others = game.players
                .where((p) => p.teamId != player.teamId)
                .expand((p) => p.pieces)
                .toList();
            final activeOthers = others
                .where((p) =>
                    p.state != PieceState.home &&
                    p.state != PieceState.finished)
                .toSet();
            final wasHome = piece.state == PieceState.home;
            await tester.ensureVisible(canvas);
            final bounds = tester.getRect(canvas);
            final rect = DaayakattaiBoardGeometry.boardRect(bounds.size);
            Offset point;
            if (wasHome) {
              point = DaayakattaiBoardGeometry.homePieceOffset(
                  rect, player.armIndex, piece.id);
            } else {
              final coord = piece.coordinate!;
              point =
                  DaayakattaiBoardGeometry.cellCenter(rect, coord.x, coord.y);
              final stacked =
                  player.pieces.where((p) => p.coordinate == coord).toList();
              final offset =
                  (stacked.indexOf(piece) - (stacked.length - 1) / 2) *
                      rect.width /
                      15 *
                      .22;
              point += Offset(offset, offset);
            }
            await tester.tapAt(bounds.topLeft + point);
            await tester.pump();
            expect(painter().movingPieceKey, isNotNull,
                reason: 'Legal piece tap should start a move');
            await tester.pump(const Duration(milliseconds: 210));
            await tester.pump(const Duration(milliseconds: 2100));
            expect(piece.pathStep, move.targetIndex,
                reason: 'Tapped piece must reach its destination from $before');
            if (!game.isGameOver) {
              // Let an unusable remaining bank pass; never pumpAndSettle on the pulsing board.
              await tester.pump(const Duration(milliseconds: 10));
            }
            actualCuts.update(
                player.id,
                (n) =>
                    n +
                    activeOthers
                        .where((p) => p.state == PieceState.home)
                        .length,
                ifAbsent: () => activeOthers
                    .where((p) => p.state == PieceState.home)
                    .length);
            moves++;
          }
          expect(tester.takeException(), isNull,
              reason: 'UI failure at action $actions');
        }
        expect(game.isGameOver, isTrue, reason: 'Game failed to finish');
        expect(observedTurns, {0, 1, 2, 3});
        if (mode.isTeamMode) {
          expect(
              game.players
                  .where((p) => p.teamId == game.winningTeamId)
                  .every((p) => p.allFinished),
              isTrue);
        } else {
          expect(game.finishedRankings.toSet(), {0, 1, 2, 3});
        }
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 900));
        expect(find.textContaining('வெற்றி!'), findsOneWidget);
        expect(saved.values.any((v) => v.contains('winnerTeamId')), isTrue,
            reason: 'Completed match must be persisted');
        final history = jsonDecode(saved['daayakattai_matches']!) as List;
        final record = history.single as Map<String, dynamic>;
        final stats = record['statsPerPlayer'] as Map<String, dynamic>;
        for (var id = 0; id < 4; id++) {
          final stat = stats['fallback-$id'] as Map<String, dynamic>;
          expect(stat['rollsCount'], actualRolls[id] ?? 0);
          expect(stat['dhavamsRolled'], actualOnes[id] ?? 0);
          expect(stat['pannirendusRolled'], actualTwelves[id] ?? 0);
          expect(stat['piecesCut'], actualCuts[id] ?? 0);
          expect(
              stat['piecesFinished'],
              game.players[id].pieces
                  .where((p) => p.state == PieceState.finished)
                  .length);
        }
        // ignore: avoid_print
        print(
            'FULL UI mode=${mode.name} coins=$coins actions=$actions rolls=$rolls moves=$moves passes=$passes rankings=${game.finishedRankings} saved=${jsonEncode(saved.keys.toList())}');
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      }, timeout: const Timeout(Duration(minutes: 10)));
    }
  }

  test('Board painter repaints when active player changes (ISS-007)', () {
    final game = DaayakattaiGame(mode: GameMode.fourPlayer, random: Random(7));
    final first = DaayakattaiBoardPainter(
      game: game,
      validPieceKeys: const {},
      pulse: 0,
    );
    game.debugSetupGameState(currentPlayerIndex: 2, rollingPhase: true);
    final second = DaayakattaiBoardPainter(
      game: game,
      validPieceKeys: const {},
      pulse: 0,
    );
    expect(first.activeArm, 0);
    expect(second.activeArm, 2);
    expect(second.shouldRepaint(first), isTrue);

    final same = DaayakattaiBoardPainter(
      game: game,
      validPieceKeys: const {},
      pulse: 0,
    );
    expect(same.shouldRepaint(second), isFalse);

    game.debugSetupPiece(2, 0, PieceState.outer, pathStep: 4);
    final moved = DaayakattaiBoardPainter(
      game: game,
      validPieceKeys: const {},
      pulse: 0,
    );
    expect(moved.shouldRepaint(same), isTrue);
  });
}
