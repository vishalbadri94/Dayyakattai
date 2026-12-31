import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daayakattai_app/widgets/dice_animation_widget.dart';
import 'package:daayakattai_app/services/daayakattai_audio_service.dart';

void main() {
  group('DiceAnimationWidget Tests', () {
    testWidgets(
        'renders idle state with tap to roll prompt when canRoll is true',
        (tester) async {
      bool tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DiceAnimationWidget(
              rollValue: 0,
              isRolling: false,
              canRoll: true,
              onTap: () => tapped = true,
            ),
          ),
        ),
      );

      expect(find.text('🎲 தட்டவும் / Tap to Roll'), findsOneWidget);

      await tester.tap(find.byType(DiceAnimationWidget));
      expect(tapped, isTrue);
    });

    testWidgets('renders rolling indicator during active roll', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DiceAnimationWidget(
              rollValue: 0,
              isRolling: true,
              canRoll: false,
            ),
          ),
        ),
      );

      expect(find.text('உருளுகிறது... / Rolling...'), findsOneWidget);
    });

    testWidgets('renders correct Tamil and English label for Dhayam (1)',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DiceAnimationWidget(
              rollValue: 1,
              die1: 0,
              die2: 1,
              isRolling: false,
              canRoll: false,
            ),
          ),
        ),
      );

      expect(find.text('1 - தாயம் (Dhayam)'), findsOneWidget);
    });

    testWidgets(
        'renders correct Tamil label for Pannirendu (12) when both dice are 0',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DiceAnimationWidget(
              rollValue: 12,
              die1: 0,
              die2: 0,
              isRolling: false,
              canRoll: false,
            ),
          ),
        ),
      );

      expect(find.text('12 - பன்னிரண்டு (Pannirendu)'), findsOneWidget);
    });

    testWidgets('renders correct label for Vaikal (5)', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DiceAnimationWidget(
              rollValue: 5,
              die1: 2,
              die2: 3,
              isRolling: false,
              canRoll: false,
            ),
          ),
        ),
      );

      expect(find.text('5 - வைகல் (Vaikal)'), findsOneWidget);
    });
  });

  testWidgets('Hand toss finishes once and reveals the actual faces',
      (tester) async {
    var completed = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: DiceAnimationWidget(
      rollValue: 5,
      die1: 2,
      die2: 3,
      isRolling: true,
      onAnimationComplete: () => completed++,
    ))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(completed, 0);
    await tester.pump(const Duration(milliseconds: 732));
    expect(completed, 1);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: DiceAnimationWidget(
      rollValue: 5,
      die1: 2,
      die2: 3,
      isRolling: false,
      onAnimationComplete: () => completed++,
    ))));
    expect(find.text('5 - வைகல் (Vaikal)'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 900));
    expect(completed, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Flick gesture triggers a roll once', (tester) async {
    var rolls = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Center(
                child: DiceAnimationWidget(
      rollValue: 0,
      isRolling: false,
      canRoll: true,
      onTap: () => rolls++,
    )))));
    await tester.fling(
        find.byType(DiceAnimationWidget), const Offset(0, -40), 600);
    expect(rolls, 1);
  });

  group('DaayakattaiAudioService Dice Sound Tests', () {
    testWidgets('Sound off prevents playback on both effect paths',
        (tester) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel(
                  'plugins.it_nomads.com/flutter_secure_storage'),
              (_) async => 'false');
      final audio = DaayakattaiAudioService();
      await audio.playDiceRollSound();
      await audio.playMarbleTapSound();
      expect(tester.takeException(), isNull);
    });
  });
}
