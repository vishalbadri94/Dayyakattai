import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import 'dart:math' as math;
import 'game_sound_player.dart';
import 'daayakattai_storage_service.dart';

enum Language { tamil, english }

class DaayakattaiAudioService {
  // Singleton instance
  static final DaayakattaiAudioService _instance =
      DaayakattaiAudioService._internal();
  factory DaayakattaiAudioService() => _instance;
  DaayakattaiAudioService._internal();

  final FlutterTts _flutterTts = FlutterTts();
  final GameSoundPlayer _sounds = GameSoundPlayer();
  final math.Random _sfxRandom = math.Random();
  bool _isInitialized = false;
  bool _isSpeaking = false;
  bool? _soundEnabled;
  bool? _voiceEnabled;

  // Current language setting
  static Language language = Language.tamil;

  static void updatePreferences({bool? soundEnabled, bool? voiceEnabled}) {
    if (soundEnabled != null) _instance._soundEnabled = soundEnabled;
    if (voiceEnabled != null) _instance._voiceEnabled = voiceEnabled;
  }

  // Tamil number translations for dice rolls (1-12)
  static const Map<int, String> _tamilNumbers = {
    1: 'தாயம்',
    2: 'இரண்டு',
    3: 'மூன்று',
    4: 'நான்கு',
    5: 'வைகல்',
    6: 'ஆறு',
    7: 'ஏழு',
    8: 'எட்டு',
    9: 'ஒன்பது',
    10: 'பத்து',
    11: 'பதினொன்று',
    12: 'பன்னிரண்டு',
  };

  /// Initialize the TTS engine with current language settings
  Future<void> init() async {
    if (_isInitialized) return;

    try {
      // Set language based on current selection
      await _flutterTts
          .setLanguage(language == Language.tamil ? 'ta-IN' : 'en-US');
      // Set pitch for clear, natural voice
      await _flutterTts.setPitch(1.0);
      // Slow speech rate for elderly-friendly clarity
      await _flutterTts.setSpeechRate(0.45);
      // Set volume to maximum for better audibility
      await _flutterTts.setVolume(1.0);

      // Set completion handler to reset speaking flag
      _flutterTts.setCompletionHandler(() {
        _isSpeaking = false;
      });

      _flutterTts.setErrorHandler((error) {
        _isSpeaking = false;
        debugPrint('TTS Error: $error');
      });

      _soundEnabled = await DaayakattaiStorageService.getSoundEnabled();
      _voiceEnabled = await DaayakattaiStorageService.getVoiceEnabled();
      unawaited(_sounds.warmUp(const [
        'audio/brass_toss.wav',
        'audio/piece_tap.wav',
      ]));

      _isInitialized = true;
      debugPrint('DaayakattaiAudioService initialized successfully');
    } catch (e) {
      debugPrint('Failed to initialize TTS: $e');

      _isInitialized = false;
    }
  }

  /// Set the language for TTS
  static Future<void> setLanguage(Language lang) async {
    language = lang;
    await _instance._flutterTts
        .setLanguage(lang == Language.tamil ? 'ta-IN' : 'en-US');
    debugPrint(
        'Language set to: ${lang == Language.tamil ? 'Tamil' : 'English'}');
  }

  /// Internal method to speak text with error handling
  Future<void> _speak(String text) async {
    final voiceEnabled =
        _voiceEnabled ??= await DaayakattaiStorageService.getVoiceEnabled();
    if (!voiceEnabled) return;
    if (!_isInitialized) {
      debugPrint('TTS not initialized. Attempting to initialize...');
      await init();
      final recheckedVoice =
          _voiceEnabled ??= await DaayakattaiStorageService.getVoiceEnabled();
      if (!recheckedVoice) return;
      if (!_isInitialized) {
        debugPrint('TTS initialization failed. Cannot speak: $text');
        return;
      }
    }

    try {
      if (_isSpeaking) {
        // Stop any ongoing speech before speaking new text
        await _flutterTts.stop();
      }
      _isSpeaking = true;
      await _flutterTts.speak(text);
      debugPrint('Speaking: $text');
    } catch (e) {
      _isSpeaking = false;
      debugPrint('Failed to speak: $e');
    }
  }

  Future<void> playMarbleTapSound() => _playEffect(
        'audio/piece_tap.wav',
        volume: 0.62,
        rate: 0.96 + _sfxRandom.nextDouble() * 0.08,
      );

  Future<void> playDiceRollSound() => _playEffect('audio/brass_toss.wav');

  Future<void> playCaptureSound() => _playEffect(
        'audio/capture_vettu.wav',
        volume: 0.78,
        rate: 0.97 + _sfxRandom.nextDouble() * 0.06,
      );

  Future<void> playBonusRollSound() => _playEffect(
        'audio/bonus_chime.wav',
        volume: 0.68,
      );

  Future<void> playPieceFinishSound() => _playEffect(
        'audio/piece_finish.wav',
        volume: 0.74,
      );

  Future<void> playVictoryFanfare() => _playEffect(
        'audio/victory_fanfare.wav',
        volume: 0.80,
      );

  Future<void> _playEffect(
    String asset, {
    double volume = 0.65,
    double rate = 1.0,
  }) async {
    try {
      final soundEnabled =
          _soundEnabled ??= await DaayakattaiStorageService.getSoundEnabled();
      if (!soundEnabled) return;
      await _sounds.play(asset, volume: volume, rate: rate);
    } catch (e) {
      debugPrint('Sound playback unavailable: $e');
    }
  }

  /// Announce dice roll value
  Future<void> speakRoll(int value) async {
    if (value < 1 || value > 12) {
      debugPrint('Invalid dice roll value: $value');
      return;
    }

    String message;
    if (language == Language.tamil) {
      String tamilNumber = _tamilNumbers[value] ?? 'தெரியவில்லை';
      message = 'தாயம் $tamilNumber';
    } else {
      message = 'You rolled $value';
    }
    await _speak(message);
  }

  /// Announce player's turn
  Future<void> speakTurn(String playerName) async {
    if (playerName.isEmpty) {
      debugPrint('Empty player name provided');
      return;
    }

    String message;
    if (language == Language.tamil) {
      message = '$playerName, உங்கள் முறை';
    } else {
      message = '$playerName, your turn';
    }
    await _speak(message);
  }

  /// Announce pawn capture
  Future<void> speakCut() async {
    String message;
    if (language == Language.tamil) {
      message = 'வெட்டு! காய் வெட்டப்பட்டது!';
    } else {
      message = 'Cut! Pawn captured!';
    }
    await _speak(message);
  }

  /// Announce victory celebration
  Future<void> speakVictory(int teamId) async {
    if (teamId < 0) {
      debugPrint('Invalid team ID: $teamId');
      return;
    }

    final teamNumber = teamId + 1;
    String message;
    if (language == Language.tamil) {
      message = 'வெற்றி! குழு $teamNumber வெற்றி பெற்றது!';
    } else {
      message = 'Victory! Team $teamNumber wins!';
    }
    await _speak(message);
  }

  /// Stop any ongoing speech
  Future<void> stop() async {
    try {
      await _flutterTts.stop();
      _isSpeaking = false;
    } catch (e) {
      debugPrint('Failed to stop TTS: $e');
    }
  }

  /// Dispose the TTS engine
  Future<void> dispose() async {
    try {
      await _flutterTts.stop();
      await _sounds.dispose();
      _isInitialized = false;
      _isSpeaking = false;
      _soundEnabled = null;
      _voiceEnabled = null;
      debugPrint('DaayakattaiAudioService disposed');
    } catch (e) {
      debugPrint('Failed to dispose TTS: $e');
    }
  }
}
