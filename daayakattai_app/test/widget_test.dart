import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daayakattai_app/main.dart';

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

  testWidgets('Daayakattai app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const DaayakattaiApp());
    expect(find.byType(DaayakattaiApp), findsOneWidget);

    // Advance past SplashScreen's 1.5s timer
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  });
}
