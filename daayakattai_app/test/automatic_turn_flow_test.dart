import 'dart:math';
import 'dart:ui' show SemanticsAction;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daayakattai_app/daayakattai_board.dart';
import 'package:daayakattai_app/daayakattai_engine.dart';
import 'package:daayakattai_app/widgets/dice_animation_widget.dart';

class _Sequence implements Random {
  _Sequence(this.values);
  final List<int> values;
  int index = 0;
  @override
  int nextInt(int max) => values[index++ % values.length];
  @override
  bool nextBool() => false;
  @override
  double nextDouble() => 0;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
            (_) async => 'false');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('flutter_tts'), (_) async => 1);
  });
  Future<void> open(WidgetTester tester, List<int> rolls,
      {int coins = 4}) async {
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
                initialMode: GameMode.fourPlayer,
                coinsPerPlayer: coins,
                random: _Sequence(rolls)))));
    await tester.pumpAndSettle();
  }

  Future<void> roll(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const ValueKey('roll-button')));
    await tester.tap(find.byKey(const ValueKey('roll-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1340));
  }

  testWidgets('A browser-style coin control moves its exact piece at a junction', (tester) async {
    await open(tester,[0,1,1,1]);
    await roll(tester);
    await roll(tester);
    final canvas=find.byWidgetPredicate((w)=>w is CustomPaint && w.painter is DaayakattaiBoardPainter);
    final game=(tester.widget<CustomPaint>(canvas).painter! as DaayakattaiBoardPainter).game;
    game.debugSetupPiece(1,0,PieceState.outer,pathStep:12);
    game.debugSetupPiece(1,2,PieceState.outer,pathStep:0);
    game.debugSetupGameState(currentPlayerIndex:1,rollingPhase:false,customRolls:[6,5,3]);
    // ignore: invalid_use_of_protected_member
    tester.state(find.byType(DaayakattaiBoard)).setState(() {});
    await tester.pump();
    await tester.tap(find.widgetWithText(OutlinedButton,'6'));
    await tester.pump();
    await tester.ensureVisible(canvas);
    await tester.tap(find.byKey(const ValueKey('piece-action-1-0')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds:210));
    await tester.pump(const Duration(milliseconds:1100));
    expect(game.players[1].pieces[0].pathStep,18);
    expect(game.players[1].pieces[2].pathStep,0);
    expect(game.pendingRolls.map((r)=>r.value),[5,3]);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Each legal coin has its own working accessibility action', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, [0,1,1,1]); // deploy value and then end rolling
    await roll(tester);
    await roll(tester);
    final nodes = <SemanticsNode>[];
    void visit(SemanticsNode node) {
      if (node.label.contains('காய் / piece')) nodes.add(node);
      node.visitChildren((child) { visit(child); return true; });
    }
    visit(tester.binding.pipelineOwner.semanticsOwner!.rootSemanticsNode!);
    expect(nodes.length,4);
    final first=nodes.singleWhere((node)=>node.label.contains('piece 1.'));
    tester.binding.pipelineOwner.semanticsOwner!.performAction(first.id,SemanticsAction.tap);
    await tester.pump();
    await tester.pump(const Duration(milliseconds:210));
    await tester.pump(const Duration(milliseconds:350));
    final canvas=find.byWidgetPredicate((w)=>w is CustomPaint && w.painter is DaayakattaiBoardPainter);
    final game=(tester.widget<CustomPaint>(canvas).painter! as DaayakattaiBoardPainter).game;
    expect(game.players[0].pieces[0].state,PieceState.outer);
    expect(game.players[0].pieces.skip(1).every((p)=>p.state==PieceState.home),isTrue);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    semantics.dispose();
  });

  testWidgets('Unusable roll advances automatically without a Skip control',
      (tester) async {
    final handle = tester.ensureSemantics();

    await open(tester, [1, 1]); // 2 cannot deploy a home piece
    await roll(tester);
    expect(find.textContaining('Skip'), findsNothing);
    expect(find.textContaining('No legal move'), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const ValueKey('roll-value'))).data,
        '2');
    final dice = tester.getRect(find.byType(DiceAnimationWidget));
    final result = tester.getRect(find.byKey(const ValueKey('roll-result')));
    expect(dice.right, lessThanOrEqualTo(result.left));
    expect(find.byKey(const ValueKey('dice-feedback')), findsNothing);
    await tester.pump(const Duration(milliseconds: 1700));
    expect(find.bySemanticsLabel(RegExp(r'Player 2\. .*Roll the sticks')),
        findsOneWidget);
    expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('roll-button')))
            .onPressed,
        isNotNull);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    handle.dispose();
  });
  testWidgets('A banked legal move is preserved, not automatically passed',
      (tester) async {
    final handle = tester.ensureSemantics();

    await open(
        tester, [0, 1, 1, 1]); // 1 bonus, then 2; deploy remains available
    await roll(tester);
    await roll(tester);
    await tester.pump(const Duration(milliseconds: 1800));
    expect(find.bySemanticsLabel(RegExp(r'Player 1\. .*highlighted piece')),
        findsOneWidget);
    expect(find.textContaining('No legal move'), findsNothing);
    expect(find.textContaining('Skip'), findsNothing);
    expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('roll-button')))
            .onPressed,
        isNull);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    handle.dispose();
  });
  testWidgets('Six-piece homes and names occupy separate corner space',
      (tester) async {
    await open(tester, [1, 1], coins: 6);
    final paint = find.byWidgetPredicate((widget) =>
        widget is CustomPaint && widget.painter is DaayakattaiBoardPainter);
    final bounds = tester.getRect(paint);
    final rect = DaayakattaiBoardGeometry.boardRect(bounds.size);
    final cell = rect.width / 15;
    for (int arm = 0; arm < 4; arm++) {
      final name = tester.getRect(find.byKey(ValueKey('home-name-$arm')));
      expect(name.center.dx < bounds.center.dx, arm == 0 || arm == 3);
      expect(name.center.dy < bounds.center.dy, arm < 2);
      for (int piece = 0; piece < 6; piece++) {
        final point = bounds.topLeft +
            DaayakattaiBoardGeometry.homePieceOffset(rect, arm, piece);
        expect(
            name.overlaps(Rect.fromCircle(center: point, radius: cell * .44)),
            isFalse,
            reason: 'Name must not cover piece $piece in home $arm');
      }
    }
    expect(find.byType(ExpansionTile), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Standalone dice feedback is below the artwork', (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: Center(
                child: DiceAnimationWidget(rollValue: 12, isRolling: false)))));
    final stage = tester.getRect(find.byKey(const ValueKey('dice-stage')));
    final feedback =
        tester.getRect(find.byKey(const ValueKey('dice-feedback')));
    expect(feedback.top, greaterThanOrEqualTo(stage.bottom));
    expect(tester.takeException(), isNull);
  });
}
