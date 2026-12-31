import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daayakattai_app/services/daayakattai_audio_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Zero-indexed first team announces victory as Team 1', () async {
    final messages = <Object?>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
        const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
        (_) async => 'true');
    messenger.setMockMethodCallHandler(const MethodChannel('flutter_tts'),
        (call) async {
      if (call.method == 'speak') messages.add(call.arguments);
      return 1;
    });
    final audio = DaayakattaiAudioService();
    await DaayakattaiAudioService.setLanguage(Language.english);
    await audio.speakVictory(0);
    expect(messages.single.toString(), contains('Victory! Team 1 wins!'));
    messages.clear();
    await DaayakattaiAudioService.setLanguage(Language.tamil);
    await audio.speakVictory(0);
    expect(messages.single.toString(), contains('குழு 1'));
    await audio.dispose();
  });
}
