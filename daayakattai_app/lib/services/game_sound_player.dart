import 'package:audioplayers/audioplayers.dart';

/// Cached, bundled sound effects, available without network access.
class GameSoundPlayer {
  AudioPlayer? _player;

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
