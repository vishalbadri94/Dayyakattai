import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daayakattai_app/screens/game_setup_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    final Map<String, String> mockValues = {};

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
      final args = methodCall.arguments as Map?;
      switch (methodCall.method) {
        case 'write':
          final key = args?['key'] as String;
          final val = args?['value'] as String;
          mockValues[key] = val;
          return null;
        case 'read':
          final key = args?['key'] as String;
          return mockValues[key] ?? '';
        case 'delete':
          final key = args?['key'] as String;
          mockValues.remove(key);
          return null;
        case 'clear':
          mockValues.clear();
          return null;
        default:
          return null;
      }
    });
  });

  testWidgets('Game Setup UI Integration Test', (WidgetTester tester) async {
    // 1. Render the game setup screen
    await tester.pumpWidget(
      const MaterialApp(
        home: GameSetupScreen(),
      ),
    );

    // Allow mock storage loading and frame rendering to settle
    await tester.pumpAndSettle();

    // Verify heritage game setup screen loads correctly
    expect(find.text('Make room for a good game.'), findsOneWidget);

    // Verify Quick Match hero button is present
    expect(find.textContaining('Play Now'), findsOneWidget);

    await tester.tap(find.text('தனிப்பயன் / Custom'));
    await tester.pumpAndSettle();
    // Verify Custom Match start button is present
    expect(find.textContaining('Start Custom Match'), findsOneWidget);
  });
}

