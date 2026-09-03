import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../data/local/app_database.dart';
import '../../data/repositories/local_music_repository.dart';
import '../../services/audio_player_service.dart';
import '../../services/background_audio_handler.dart';
import '../../services/sleep_timer_service.dart';

enum MeloRepeatMode { off, one, all }

/// Reactive UI state notifier managing active track, queue, playback progress, and play history recording.
class PlayerStateNotifier extends ChangeNotifier {
  final LocalMusicRepository? repository;
  final AudioPlayerService? playerService;
  final MeloBackgroundAudioHandler? backgroundHandler;
  final SleepTimerService? sleepTimerService;

  List<Track> _queue = [];
  List<int> _shuffledIndices = [];
  int _currentIndex = -1;

  bool _isPlaying = false;
  bool _isBuffering = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _isShuffleMode = false;
  MeloRepeatMode _repeatMode = MeloRepeatMode.off;
  double _playbackSpeed = 1.0;

  bool _hasLoggedCurrentTrackHistory = false;

  StreamSubscription? _playerStateSub;
  StreamSubscription? _positionSub;
  StreamSubscription? _durationSub;

  PlayerStateNotifier({
    this.repository,
    this.playerService,
    this.backgroundHandler,
    this.sleepTimerService,
  }) {
    _subscribeToAudioEvents();
  }

  // --- GETTERS ---
  List<Track> get queue => List.unmodifiable(_queue);
  int get currentIndex => _currentIndex;
  Track? get currentTrack =>
      (_currentIndex >= 0 && _currentIndex < _queue.length) ? _queue[_currentIndex] : null;

  bool get isPlaying => _isPlaying;
  bool get isBuffering => _isBuffering;
  Duration get position => _position;
  Duration get duration => _duration;
  bool get isShuffleMode => _isShuffleMode;
  MeloRepeatMode get repeatMode => _repeatMode;
  double get playbackSpeed => _playbackSpeed;
  SleepTimerService? get sleepTimer => sleepTimerService;

  double get progressPercentage {
    if (_duration.inMilliseconds == 0) return 0.0;
    return (_position.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0);
  }

  void _subscribeToAudioEvents() {
    if (playerService == null) return;

    _playerStateSub = playerService!.playerStateStream.listen((state) {
      _isPlaying = state.playing;
      _isBuffering = state.processingState.name == 'buffering' ||
          state.processingState.name == 'loading';

      if (state.processingState.name == 'completed') {
        _onTrackCompleted();
      }
      notifyListeners();
    });

    _positionSub = playerService!.positionStream.listen((pos) {
      _position = pos;
      _checkAndRecordPlayHistory();
      notifyListeners();
    });

    _durationSub = playerService!.durationStream.listen((dur) {
      if (dur != null) {
        _duration = dur;
        notifyListeners();
      }
    });
  }

  /// Sets the active queue and starts playback at [initialIndex].
  Future<void> setQueue(List<Track> tracks, {int initialIndex = 0}) async {
    if (tracks.isEmpty) return;

    _queue = List.from(tracks);
    _currentIndex = initialIndex.clamp(0, _queue.length - 1);
    _generateShuffleIndices();

    await _playCurrentIndex();
  }

  /// Plays a specific track directly, inserting it into queue if missing.
  Future<void> playTrack(Track track) async {
    final existingIndex = _queue.indexWhere((t) => t.id == track.id);
    if (existingIndex != -1) {
      _currentIndex = existingIndex;
    } else {
      _queue.add(track);
      _currentIndex = _queue.length - 1;
      _generateShuffleIndices();
    }
    await _playCurrentIndex();
  }

  Future<void> _playCurrentIndex() async {
    final track = currentTrack;
    if (track == null) return;

    _position = Duration.zero;
    _duration = track.durationMs != null
        ? Duration(milliseconds: track.durationMs!)
        : Duration.zero;
    _hasLoggedCurrentTrackHistory = false;
    _isPlaying = true;
    notifyListeners();

    if (playerService != null) {
      final loadedDuration = await playerService!.playUri(track.uriPath);
      if (loadedDuration != null) {
        _duration = loadedDuration;
      }
    }

    if (backgroundHandler != null) {
      backgroundHandler!.updateMediaItem(
        MediaItem(
          id: track.id.toString(),
          title: track.title,
          artist: 'Artist ID ${track.artistId ?? "Unknown"}',
          duration: _duration,
        ),
      );
    }
  }

  /// Toggles playback pause/resume state.
  Future<void> togglePlayPause() async {
    if (currentTrack == null && _queue.isNotEmpty) {
      _currentIndex = 0;
      await _playCurrentIndex();
      return;
    }

    if (_isPlaying) {
      _isPlaying = false;
      await playerService?.pause();
      await backgroundHandler?.pause();
    } else {
      _isPlaying = true;
      await playerService?.play();
      await backgroundHandler?.play();
    }
    notifyListeners();
  }

  /// Seeks playback to target position.
  Future<void> seek(Duration targetPosition) async {
    _position = targetPosition;
    _checkAndRecordPlayHistory();
    notifyListeners();

    await playerService?.seek(targetPosition);
    await backgroundHandler?.seek(targetPosition);
  }

  /// Advances to next track in queue with repeat and shuffle support.
  Future<void> playNext() async {
    if (_queue.isEmpty) return;

    if (_repeatMode == MeloRepeatMode.one) {
      await _playCurrentIndex();
      return;
    }

    if (_isShuffleMode && _shuffledIndices.isNotEmpty) {
      final currentShufflePos = _shuffledIndices.indexOf(_currentIndex);
      if (currentShufflePos < _shuffledIndices.length - 1) {
        _currentIndex = _shuffledIndices[currentShufflePos + 1];
      } else if (_repeatMode == MeloRepeatMode.all) {
        _currentIndex = _shuffledIndices.first;
      } else {
        _isPlaying = false;
        notifyListeners();
        return;
      }
    } else {
      if (_currentIndex < _queue.length - 1) {
        _currentIndex++;
      } else if (_repeatMode == MeloRepeatMode.all) {
        _currentIndex = 0;
      } else {
        _isPlaying = false;
        notifyListeners();
        return;
      }
    }

    await _playCurrentIndex();
  }

  /// Skips to previous track or restarts track if position > 3 seconds.
  Future<void> playPrevious() async {
    if (_queue.isEmpty) return;

    if (_position.inSeconds > 3) {
      await seek(Duration.zero);
      return;
    }

    if (_isShuffleMode && _shuffledIndices.isNotEmpty) {
      final currentShufflePos = _shuffledIndices.indexOf(_currentIndex);
      if (currentShufflePos > 0) {
        _currentIndex = _shuffledIndices[currentShufflePos - 1];
      } else {
        _currentIndex = _shuffledIndices.last;
      }
    } else {
      if (_currentIndex > 0) {
        _currentIndex--;
      } else {
        _currentIndex = _queue.length - 1;
      }
    }

    await _playCurrentIndex();
  }

  /// Toggles shuffle mode.
  void toggleShuffle() {
    _isShuffleMode = !_isShuffleMode;
    if (_isShuffleMode) {
      _generateShuffleIndices();
    }
    notifyListeners();
  }

  /// Cycles repeat mode: off -> all -> one -> off.
  void cycleRepeatMode() {
    switch (_repeatMode) {
      case MeloRepeatMode.off:
        _repeatMode = MeloRepeatMode.all;
        break;
      case MeloRepeatMode.all:
        _repeatMode = MeloRepeatMode.one;
        break;
      case MeloRepeatMode.one:
        _repeatMode = MeloRepeatMode.off;
        break;
    }
    notifyListeners();
  }

  /// Reorders queue positions.
  void reorderQueue(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= _queue.length) return;
    if (newIndex < 0 || newIndex > _queue.length) return;

    if (oldIndex < newIndex) {
      newIndex -= 1;
    }

    final item = _queue.removeAt(oldIndex);
    _queue.insert(newIndex, item);

    if (_currentIndex == oldIndex) {
      _currentIndex = newIndex;
    } else if (oldIndex < _currentIndex && newIndex >= _currentIndex) {
      _currentIndex--;
    } else if (oldIndex > _currentIndex && newIndex <= _currentIndex) {
      _currentIndex++;
    }

    _generateShuffleIndices();
    notifyListeners();
  }

  /// Pauses playback.
  Future<void> pause() async {
    _isPlaying = false;
    await playerService?.pause();
    await backgroundHandler?.pause();
    notifyListeners();
  }

  void _generateShuffleIndices() {
    _shuffledIndices = List.generate(_queue.length, (i) => i);
    _shuffledIndices.shuffle();
  }

  /// Sets playback speed (e.g. 0.5x, 1.0x, 1.5x, 2.0x).
  Future<void> setPlaybackSpeed(double speed) async {
    if (speed <= 0) return;
    _playbackSpeed = speed;
    if (playerService != null) {
      await playerService!.setSpeed(speed);
    }
    notifyListeners();
  }

  void _onTrackCompleted() {
    _recordPlayHistoryInternal(completion: 1.0);
    if (sleepTimerService != null && sleepTimerService!.isEndOfTrack) {
      sleepTimerService!.onTrackCompleted();
      pause();
      return;
    }
    playNext();
  }

  void _checkAndRecordPlayHistory() {
    if (_hasLoggedCurrentTrackHistory) return;

    if (_duration.inSeconds > 0) {
      final percentage = _position.inMilliseconds / _duration.inMilliseconds;
      if (percentage >= 0.8) {
        _recordPlayHistoryInternal(completion: percentage.clamp(0.0, 1.0));
      }
    }
  }

  void _recordPlayHistoryInternal({required double completion}) {
    final track = currentTrack;
    if (track == null || _hasLoggedCurrentTrackHistory) return;

    _hasLoggedCurrentTrackHistory = true;
    if (repository != null) {
      repository!.recordPlayHistory(
        PlayHistoryCompanion(
          trackId: Value(track.id),
          playedAt: Value(DateTime.now()),
          completionPercentage: Value(completion),
        ),
      );
    }
  }

  @override
  void dispose() {
    _playerStateSub?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    super.dispose();
  }
}
