import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

/// Cached, bundled sound effects, available without network access.
class GameSoundPlayer {
  AudioPlayer? _player;

  Future<void> warmUp(List<String> assets) async {
    try {
      await AudioCache.instance.loadAll(assets);
      if (kIsWeb) {
        final player = _player ??= AudioPlayer();
        if (assets.isNotEmpty) {
          await player.setSource(AssetSource(assets.first));
        }
      }
    } catch (_) {
      // Ignore platforms or test mocks that do not support audio preloading.
    }
  }

  Future<void> play(
    String asset, {
    double volume = 0.65,
    double rate = 1.0,
  }) async {
    final player = _player ??= AudioPlayer();
    await player.stop();
    try {
      await player.setPlaybackRate(rate);
    } catch (_) {
      // Ignore platforms or test mocks that do not support playback rate.
    }
    await player.play(AssetSource(asset), volume: volume);
  }

  Future<void> dispose() async {
    final player = _player;
    _player = null;
    await player?.dispose();
  }
}
