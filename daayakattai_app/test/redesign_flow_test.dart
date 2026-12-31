import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daayakattai_app/main.dart';
import 'package:daayakattai_app/screens/home_screen.dart';
import 'package:daayakattai_app/screens/game_setup_screen.dart';
import 'package:daayakattai_app/daayakattai_board.dart';
import 'package:daayakattai_app/daayakattai_engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final entry in {
      'Preview': r'C:\Windows\Fonts\segoeui.ttf',
      'TamilPreview': r'C:\Windows\Fonts\Nirmala.ttc',
      'MaterialIcons':
          r'C:\src\flutter\bin\cache\artifacts\material_fonts\MaterialIcons-Regular.otf',
      'Georgia': r'C:\Windows\Fonts\georgia.ttf',
    }.entries) {
      if (!File(entry.value).existsSync()) continue;
      final loader = FontLoader(entry.key);
      loader.addFont(Future.value(
          ByteData.sublistView(File(entry.value).readAsBytesSync())));
      await loader.load();
    }
  });
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('flutter_tts'), (_) async => 1);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
            (_) async => null);
  });

  for (final size in [const Size(412, 915), const Size(1440, 1000)]) {
    testWidgets('Home and play selection at ${size.width}', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final boundaryKey = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
          key: boundaryKey,
          child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: ThemeData.dark(useMaterial3: true).copyWith(
                  textTheme: ThemeData.dark().textTheme.apply(
                      fontFamily: 'Preview',
                      fontFamilyFallback: ['TamilPreview']),
                  filledButtonTheme: FilledButtonThemeData(
                      style: FilledButton.styleFrom(
                    minimumSize: const Size(64, 64),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 28, vertical: 18),
                    backgroundColor: const Color(0xFFD8BB83),
                    foregroundColor: const Color(0xFF102A23),
                    textStyle: const TextStyle(
                        fontFamily: 'Preview',
                        fontFamilyFallback: ['TamilPreview'],
                        fontSize: 18),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18)),
                  ))),
              home: const Scaffold(body: SafeArea(child: HomeScreen())))));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.runAsync(() async {
        final boundary = boundaryKey.currentContext!.findRenderObject()
            as RenderRepaintBoundary;
        final picture = await boundary.toImage();
        final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
        final file =
            File('../docs/captures/redesign_home_${size.width.toInt()}.png');
        file.parent.createSync(recursive: true);
        file.writeAsBytesSync(bytes!.buffer.asUint8List());
        picture.dispose();
      });
      await tester.tap(find.text('விளையாடலாம் / Let’s play'));
      await tester.pumpAndSettle();
      expect(find.text('Make room for a good game.'), findsOneWidget);
      expect(find.textContaining('Quick Match'), findsOneWidget);
      expect(find.textContaining('Start vs NPC'), findsNothing);
      await tester.tap(find.text('கணினி / Computer'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Start vs NPC'), findsOneWidget);
      expect(find.textContaining('Quick Match'), findsNothing);
      await tester.tap(find.text('தனிப்பயன் / Custom'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Coins per team'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  for (final size in [
    const Size(320, 568),
    const Size(413, 915),
    const Size(412, 915),
    const Size(768, 1024),
    const Size(1024, 768),
    const Size(1440, 900)
  ]) {
    testWidgets('Gameplay fits ${size.width} x ${size.height}', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
          key: key,
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(size.width == 413 ? 1.5 : 1)),
                child: child!),
            debugShowCheckedModeBanner: false,
            theme: ThemeData.dark(useMaterial3: true).copyWith(
                textTheme: ThemeData.dark().textTheme.apply(
                    fontFamily: 'Preview',
                    fontFamilyFallback: ['TamilPreview'])),
            home: const Scaffold(
                body: DaayakattaiBoard(initialMode: GameMode.fourPlayer)),
          )));
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('current-turn-banner')), findsNothing);
      expect(find.byKey(const ValueKey('roll-button')), findsOneWidget);
      expect(find.byKey(const ValueKey('dice-stage')), findsOneWidget);
      final boardFinder = find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is DaayakattaiBoardPainter);
      final boardSize = tester.getSize(boardFinder);
      if (size.width == 320) {
        expect(boardSize.width, greaterThanOrEqualTo(310));
      } else if (size.width == 412) {
        expect(boardSize.width, greaterThanOrEqualTo(400));
      } else if (size.width == 768) {
        expect(boardSize.width, greaterThanOrEqualTo(750));
      } else if (size.width == 1024) {
        expect(boardSize.height, greaterThanOrEqualTo(740));
      } else if (size.width == 1440) {
        expect(boardSize.height, greaterThanOrEqualTo(870));
      }
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final picture = await boundary.toImage();
        final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
        final file =
            File('../docs/captures/redesign_game_${size.width.toInt()}.png');
        file.parent.createSync(recursive: true);
        file.writeAsBytesSync(bytes!.buffer.asUint8List());
        picture.dispose();
      });
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  for (final size in [const Size(412, 915), const Size(1440, 900)]) {
    testWidgets('Dashboard sections fit ${size.width}', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: const DaayakattaiDashboardScreen()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: "Dashboard layout");
      for (final icon in [
        Icons.person_outline,
        Icons.people_outline,
        Icons.emoji_events_outlined,
        Icons.settings_outlined
      ]) {
        await tester.tap(find.byIcon(icon).first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: "Dashboard layout");
      }
    });
  }
  for (final style in [0, 1]) {
    testWidgets('Six-piece selection reaches the game for play style $style',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: GameSetupScreen(initialPlayStyle: style)));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('piece-count-4')), findsOneWidget);
      expect(find.byKey(const ValueKey('piece-count-5')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('piece-count-6')));
      await tester.pumpAndSettle();
      final start =
          find.textContaining(style == 0 ? 'Play Now' : 'Start vs NPC');
      await tester.ensureVisible(start);
      await tester.tap(start);
      await tester.pumpAndSettle();
      expect(
          tester
              .widget<DaayakattaiBoard>(find.byType(DaayakattaiBoard))
              .coinsPerPlayer,
          6);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  testWidgets('Mid-game Chess+Ludo visual cues render cleanly at 412',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData.dark(useMaterial3: true).copyWith(
              textTheme: ThemeData.dark().textTheme.apply(
                  fontFamily: 'Preview',
                  fontFamilyFallback: ['TamilPreview'])),
          home: const Scaffold(
              body: DaayakattaiBoard(initialMode: GameMode.fourPlayer)),
        )));
    await tester.pump(const Duration(milliseconds: 300));
    final canvas = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is DaayakattaiBoardPainter);
    final painterBefore =
        tester.widget<CustomPaint>(canvas).painter! as DaayakattaiBoardPainter;
    final game = painterBefore.game;
    // Set up realistic mid-game tactical state:
    // - Red has Vettu unlocked, piece 0 at step 10 (outer track) and piece 1 finished
    // - Blue has a Jodu pair (pieces 0 & 1) at step 8
    // - Green has a vulnerable single piece at Red's step 14 (4 steps ahead of Red piece 0)
    game.players[0].hasVettu = true;
    game.debugSetupPiece(0, 0, PieceState.outer, pathStep: 10);
    game.debugSetupPiece(0, 1, PieceState.finished);
    game.debugSetupPiece(1, 0, PieceState.outer, pathStep: 8);
    game.debugSetupPiece(1, 1, PieceState.outer, pathStep: 8);
    final redTargetCoord = game.players[0].fullPath[14];
    final greenStepForRedTarget =
        game.players[2].fullPath.indexOf(redTargetCoord);
    expect(greenStepForRedTarget, greaterThanOrEqualTo(6));
    expect(Board.malaiCells.contains(redTargetCoord), isFalse);
    game.debugSetupPiece(2, 0, PieceState.outer,
        pathStep: greenStepForRedTarget);
    // Give Red banked rolls [4, 2] and trigger highlight recalculation via tapping bank chip
    game.debugSetupGameState(
        currentPlayerIndex: 0, rollingPhase: false, customRolls: [4, 2]);
    // ignore: invalid_use_of_protected_member
    tester.state(find.byType(DaayakattaiBoard)).setState(() {});
    await tester.pump();
    await tester.tap(find.widgetWithText(OutlinedButton, '4'));
    await tester.pump(const Duration(milliseconds: 120));
    final painterAfter =
        tester.widget<CustomPaint>(canvas).painter! as DaayakattaiBoardPainter;
    expect(painterAfter.legalDestinations, isNotEmpty);
    expect(painterAfter.captureDestinations, isNotEmpty);
    expect(tester.takeException(), isNull);
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final picture = await boundary.toImage();
      final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
      final file = File('../docs/captures/redesign_midgame_412.png');
      file.parent.createSync(recursive: true);
      file.writeAsBytesSync(bytes!.buffer.asUint8List());
      picture.dispose();
    });
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Player count and team setup launch expected modes and capture UI',
      (tester) async {
    for (final size in [
      const Size(412, 915),
      const Size(413, 915),
      const Size(1440, 900),
    ]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(size.width == 413 ? 1.5 : 1)),
            child: child!,
          ),
          debugShowCheckedModeBanner: false,
          theme: ThemeData.dark(useMaterial3: true).copyWith(
            textTheme: ThemeData.dark().textTheme.apply(
                fontFamily: 'Preview', fontFamilyFallback: ['TamilPreview']),
          ),
          home: const GameSetupScreen(initialPlayStyle: 3),
        ),
      ));
      await tester.pumpAndSettle();
      // Select 6 players -> defaults to 3 Teams x 2; toggle to 2 Teams x 3 and verify
      final count6 = find.byKey(const ValueKey('player-count-6'));
      await tester.ensureVisible(count6);
      await tester.tap(count6);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('team-mode-sixPlayerTeams')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('team-mode-sixPlayerTwoTeams')),
          findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final picture = await boundary.toImage();
        final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
        final file =
            File('../docs/captures/redesign_setup_${size.width.toInt()}.png');
        file.parent.createSync(recursive: true);
        file.writeAsBytesSync(bytes!.buffer.asUint8List());
        picture.dispose();
      });
      if (size.width == 412) {
        // Also verify 8 (4x2) and 12 (4x3), and switch back to 6 (3x2) + 6 coins to launch board
        final count8 = find.byKey(const ValueKey('player-count-8'));
        await tester.ensureVisible(count8);
        await tester.tap(count8);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('team-mode-eightPlayerTeams')),
            findsOneWidget);
        expect(find.byKey(const ValueKey('team-mode-eightPlayerTwoTeams')),
            findsOneWidget);

        final count12 = find.byKey(const ValueKey('player-count-12'));
        await tester.ensureVisible(count12);
        await tester.tap(count12);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('team-mode-twelvePlayerTeams')),
            findsOneWidget);
        expect(find.byKey(const ValueKey('team-mode-twelvePlayerThreeTeams')),
            findsOneWidget);

        await tester.ensureVisible(count6);
        await tester.tap(count6);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('team-mode-sixPlayerTeams')));
        await tester.pumpAndSettle();
        final coins6 = find.byKey(const ValueKey('piece-count-6'));
        await tester.ensureVisible(coins6);
        await tester.tap(coins6);
        await tester.pumpAndSettle();

        final start = find.textContaining('Start Custom Match');
        await tester.ensureVisible(start);
        await tester.tap(start);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        final board = tester.widget<DaayakattaiBoard>(find.byType(DaayakattaiBoard));
        expect(board.initialMode, GameMode.sixPlayerTeams);
        expect(board.coinsPerPlayer, 6);
        expect(tester.takeException(), isNull);
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject() as RenderRepaintBoundary;
          final picture = await boundary.toImage();
          final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
          final file = File('../docs/captures/redesign_team6_412.png');
          file.parent.createSync(recursive: true);
          file.writeAsBytesSync(bytes!.buffer.asUint8List());
          picture.dispose();
        });
      }
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('Two-team mode uses Green arm label on Team 2 home',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(const MaterialApp(
      home: DaayakattaiBoard(
        initialMode: GameMode.fourPlayerTeams,
        coinsPerPlayer: 4,
      ),
    ));
    await tester.pump();
    final arm2Home = find.ancestor(
      of: find.byKey(const ValueKey('home-name-2')),
      matching: find.byType(Semantics),
    );
    final label = tester.widget<Semantics>(arm2Home.first).properties.label ?? '';
    expect(label, contains('Green home.'));
    expect(label, isNot(contains('Blue home.')));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('App still opens through onboarding', (tester) async {
    await tester.pumpWidget(const DaayakattaiApp());
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: "Dashboard layout");
  });
}
