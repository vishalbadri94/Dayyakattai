import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daayakattai_app/main.dart';
import 'package:daayakattai_app/daayakattai_board.dart';
import 'package:daayakattai_app/daayakattai_engine.dart';

Future<void> _captureWidget(
  WidgetTester tester,
  Widget widget,
  Size size,
  String filePath,
) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;

  final repaintBoundaryKey = GlobalKey();

  await tester.pumpWidget(
    RepaintBoundary(
      key: repaintBoundaryKey,
      child: widget,
    ),
  );
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));

  await tester.runAsync(() async {
    final boundary = repaintBoundaryKey.currentContext!.findRenderObject()
        as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

    final file = File(filePath);
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(byteData!.buffer.asUint8List());
  });

  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (MethodCall methodCall) async => 1,
    );
  });
  const artifactDir =
      r'C:\Users\visha\.gemini\antigravity-ide\brain\68016ada-4cb5-49f2-b6c2-0af63a3b4cf6';

  testWidgets('Capture Full Screens Across All Form Factors', (WidgetTester tester) async {
    Widget buildDashboard() {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF190606),
          useMaterial3: true,
        ),
        home: const DaayakattaiDashboardScreen(),
      );
    }

    Widget buildScreen(Widget child) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF190606),
          useMaterial3: true,
        ),
        home: child,
      );
    }

    // 1. Phone Setup / Dashboard Screen (412 x 915)
    await _captureWidget(
      tester,
      buildDashboard(),
      const Size(412, 915),
      '$artifactDir/screen_setup_mobile.png',
    );

    // 2. Tablet Portrait Setup Screen (768 x 1024)
    await _captureWidget(
      tester,
      buildDashboard(),
      const Size(768, 1024),
      '$artifactDir/screen_setup_tablet_portrait.png',
    );

    // 3. Tablet Landscape Setup Screen (1024 x 768)
    await _captureWidget(
      tester,
      buildDashboard(),
      const Size(1024, 768),
      '$artifactDir/screen_setup_tablet_landscape.png',
    );

    // 4. Desktop Setup Screen (1440 x 900)
    await _captureWidget(
      tester,
      buildDashboard(),
      const Size(1440, 900),
      '$artifactDir/screen_setup_desktop.png',
    );

    // 5. Phone Game Board (412 x 915)
    await _captureWidget(
      tester,
      buildScreen(
        const Scaffold(
          body: DaayakattaiBoard(
            initialMode: GameMode.fourPlayer,
            coinsPerPlayer: 4,
          ),
        ),
      ),
      const Size(412, 915),
      '$artifactDir/screen_game_mobile.png',
    );

    // 6. Tablet Portrait Game Board (768 x 1024)
    await _captureWidget(
      tester,
      buildScreen(
        const Scaffold(
          body: DaayakattaiBoard(
            initialMode: GameMode.fourPlayer,
            coinsPerPlayer: 4,
          ),
        ),
      ),
      const Size(768, 1024),
      '$artifactDir/screen_game_tablet_portrait.png',
    );

    // 7. Tablet Landscape Game Board (1024 x 768)
    await _captureWidget(
      tester,
      buildScreen(
        const Scaffold(
          body: DaayakattaiBoard(
            initialMode: GameMode.fourPlayer,
            coinsPerPlayer: 4,
          ),
        ),
      ),
      const Size(1024, 768),
      '$artifactDir/screen_game_tablet_landscape.png',
    );

    // 8. Desktop Game Board (1440 x 900)
    await _captureWidget(
      tester,
      buildScreen(
        const Scaffold(
          body: DaayakattaiBoard(
            initialMode: GameMode.fourPlayer,
            coinsPerPlayer: 4,
          ),
        ),
      ),
      const Size(1440, 900),
      '$artifactDir/screen_game_desktop.png',
    );
  });
}
