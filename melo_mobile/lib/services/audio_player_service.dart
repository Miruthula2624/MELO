import 'dart:async';
import 'package:just_audio/just_audio.dart';

/// Audio player service wrapping just_audio for local media playback.
class AudioPlayerService {
  final AudioPlayer _player;

  AudioPlayerService([AudioPlayer? player]) : _player = player ?? AudioPlayer();

  AudioPlayer get player => _player;

  Stream<PlayerState> get playerStateStream => _player.playerStateStream;
  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Stream<Duration> get bufferedPositionStream => _player.bufferedPositionStream;

  bool get isPlaying => _player.playing;

  /// Loads and starts playing a local audio URI (supports file:// and content:// URIs).
  Future<Duration?> playUri(String uriPath) async {
    try {
      AudioSource source;
      if (uriPath.startsWith('content://')) {
        source = AudioSource.uri(Uri.parse(uriPath));
      } else if (uriPath.startsWith('file://')) {
        final filePath = Uri.parse(uriPath).toFilePath();
        source = AudioSource.file(filePath);
      } else {
        source = AudioSource.file(uriPath);
      }

      final duration = await _player.setAudioSource(source);
      await _player.play();
      return duration;
    } catch (_) {
      // Fallback for missing/corrupt audio files
      return null;
    }
  }

  Future<void> play() => _player.play();

  Future<void> pause() => _player.pause();

  Future<void> seek(Duration position) => _player.seek(position);

  Future<void> stop() => _player.stop();

  Future<void> setVolume(double volume) => _player.setVolume(volume);

  double get speed => _player.speed;

  Stream<double> get speedStream => _player.speedStream;

  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  Future<void> dispose() => _player.dispose();
}

