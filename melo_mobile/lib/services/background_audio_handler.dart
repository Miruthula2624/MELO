import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';
import 'audio_player_service.dart';

/// Initializes and returns the global AudioHandler background service.
Future<AudioHandler> initAudioService(AudioPlayerService playerService) async {
  return await AudioService.init(
    builder: () => MeloBackgroundAudioHandler(playerService),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.melo.music.channel.audio',
      androidNotificationChannelName: 'MELO Audio Playback',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
    ),
  );
}

/// Custom BaseAudioHandler bridging just_audio with native OS lock screen controls and MediaSession.
class MeloBackgroundAudioHandler extends BaseAudioHandler with SeekHandler {
  final AudioPlayerService _playerService;
  StreamSubscription<PlayerState>? _playerStateSub;
  StreamSubscription<Duration>? _positionSub;

  MeloBackgroundAudioHandler(this._playerService) {
    _initStreams();
  }

  void _initStreams() {
    _playerStateSub = _playerService.playerStateStream.listen((state) {
      final playing = state.playing;
      final processingState = state.processingState;

      playbackState.add(
        playbackState.value.copyWith(
          controls: [
            MediaControl.skipToPrevious,
            if (playing) MediaControl.pause else MediaControl.play,
            MediaControl.stop,
            MediaControl.skipToNext,
          ],
          systemActions: const {
            MediaAction.seek,
            MediaAction.seekForward,
            MediaAction.seekBackward,
          },
          androidCompactActionIndices: const [0, 1, 3],
          processingState: _mapProcessingState(processingState),
          playing: playing,
          updatePosition: _playerService.player.position,
          bufferedPosition: _playerService.player.bufferedPosition,
          speed: _playerService.player.speed,
        ),
      );
    });

    _positionSub = _playerService.positionStream.listen((position) {
      playbackState.add(
        playbackState.value.copyWith(
          updatePosition: position,
        ),
      );
    });
  }

  AudioProcessingState _mapProcessingState(ProcessingState state) {
    switch (state) {
      case ProcessingState.idle:
        return AudioProcessingState.idle;
      case ProcessingState.loading:
      case ProcessingState.buffering:
        return AudioProcessingState.buffering;
      case ProcessingState.ready:
        return AudioProcessingState.ready;
      case ProcessingState.completed:
        return AudioProcessingState.completed;
    }
  }

  /// Updates current lock screen MediaItem metadata.
  @override
  Future<void> updateMediaItem(MediaItem mediaItem) async {
    this.mediaItem.add(mediaItem);
  }

  @override
  Future<void> play() => _playerService.play();

  @override
  Future<void> pause() => _playerService.pause();

  @override
  Future<void> seek(Duration position) => _playerService.seek(position);

  @override
  Future<void> stop() async {
    await _playerService.stop();
    await super.stop();
  }

  Future<void> dispose() async {
    await _playerStateSub?.cancel();
    await _positionSub?.cancel();
  }
}
