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
      expect(find.textContaining('Pieces per player'), findsOneWidget);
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
      expect(find.textContaining('Roll the sticks'), findsOneWidget);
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
  testWidgets('App still opens through onboarding', (tester) async {
    await tester.pumpWidget(const DaayakattaiApp());
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: "Dashboard layout");
  });
}
