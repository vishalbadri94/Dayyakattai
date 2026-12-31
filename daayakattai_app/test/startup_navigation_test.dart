import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daayakattai_app/main.dart';
import 'package:daayakattai_app/daayakattai_board.dart';
import 'package:daayakattai_app/screens/onboarding_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Game menu opens without waiting for storage or onboarding', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
        (_) => Completer<Object?>().future);
    await tester.pumpWidget(const DaayakattaiApp());
    await tester.pump();
    expect(find.text('விளையாடலாம் / Let’s play'), findsOneWidget);
    expect(find.byType(OnboardingScreen), findsNothing);
  });
  testWidgets('Fresh startup can reach a playable game', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'), (_) async => null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (_) async => 1);
    await tester.pumpWidget(const DaayakattaiApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('விளையாடலாம் / Let’s play'));
    await tester.pumpAndSettle();
    final play = find.textContaining('Play Now');
    await tester.ensureVisible(play);
    await tester.tap(play);
    await tester.pumpAndSettle();
    expect(find.byType(DaayakattaiBoard), findsOneWidget);
    expect(find.byKey(const ValueKey('current-turn-banner')), findsNothing);
    expect(find.byKey(const ValueKey('roll-button')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
