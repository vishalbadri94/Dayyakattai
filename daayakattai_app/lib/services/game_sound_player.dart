import 'package:audioplayers/audioplayers.dart';

/// Cached, bundled sound effects, available without network access.
class GameSoundPlayer {
  AudioPlayer? _player;

  Future<void> play(String asset) async {
    final player = _player ??= AudioPlayer();
    await player.stop();
    await player.play(AssetSource(asset), volume: .65);
  }

  Future<void> dispose() async {
    final player = _player;
    _player = null;
    await player?.dispose();
  }
}
