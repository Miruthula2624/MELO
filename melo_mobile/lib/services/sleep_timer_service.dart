import 'dart:async';
import 'package:flutter/foundation.dart';

enum SleepTimerMode { none, duration, endOfTrack }

/// Service managing countdown sleep timer and end-of-track sleep triggers.
class SleepTimerService extends ChangeNotifier {
  final Future<void> Function()? onTimerExpired;

  Timer? _timer;
  SleepTimerMode _mode = SleepTimerMode.none;
  Duration _initialDuration = Duration.zero;
  Duration _remaining = Duration.zero;

  SleepTimerService({this.onTimerExpired});

  SleepTimerMode get mode => _mode;
  bool get isActive => _mode != SleepTimerMode.none;
  bool get isEndOfTrack => _mode == SleepTimerMode.endOfTrack;
  Duration get remaining => _remaining;
  Duration get initialDuration => _initialDuration;

  /// Starts a countdown sleep timer for the given duration.
  void startTimer(Duration duration) {
    cancelTimer();
    if (duration <= Duration.zero) return;

    _mode = SleepTimerMode.duration;
    _initialDuration = duration;
    _remaining = duration;
    notifyListeners();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (_remaining.inSeconds > 1) {
        _remaining = Duration(seconds: _remaining.inSeconds - 1);
        notifyListeners();
      } else {
        _remaining = Duration.zero;
        _mode = SleepTimerMode.none;
        _timer?.cancel();
        _timer = null;
        notifyListeners();
        if (onTimerExpired != null) {
          await onTimerExpired!();
        }
      }
    });
  }

  /// Sets sleep timer to pause playback at the end of the currently playing track.
  void setEndOfTrack() {
    cancelTimer();
    _mode = SleepTimerMode.endOfTrack;
    _remaining = Duration.zero;
    notifyListeners();
  }

  /// Called by player state when a track finishes playing.
  Future<void> onTrackCompleted() async {
    if (_mode == SleepTimerMode.endOfTrack) {
      _mode = SleepTimerMode.none;
      notifyListeners();
      if (onTimerExpired != null) {
        await onTimerExpired!();
      }
    }
  }

  /// Cancels any active countdown or end-of-track sleep timer.
  void cancelTimer() {
    _timer?.cancel();
    _timer = null;
    final wasActive = _mode != SleepTimerMode.none;
    _mode = SleepTimerMode.none;
    _remaining = Duration.zero;
    _initialDuration = Duration.zero;
    if (wasActive) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
