import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melo_mobile/core/theme/app_theme.dart';
import 'package:melo_mobile/core/theme/theme_controller.dart';
import 'package:melo_mobile/data/datasources/artwork_cache_manager.dart';
import 'package:melo_mobile/data/datasources/local_metadata_extractor.dart';
import 'package:melo_mobile/presentation/state/player_state_notifier.dart';
import 'package:melo_mobile/services/audio_player_service.dart';
import 'package:melo_mobile/services/sleep_timer_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Milestone 12: Sleep Timer, Speed, Themes & Cache Tests', () {
    test('1. Sleep timer countdown and expiration triggers callback', () async {
      bool pauseTriggered = false;
      final timerService = SleepTimerService(
        onTimerExpired: () async {
          pauseTriggered = true;
        },
      );

      expect(timerService.isActive, isFalse);
      expect(timerService.mode, SleepTimerMode.none);

      timerService.startTimer(const Duration(seconds: 1));
      expect(timerService.isActive, isTrue);
      expect(timerService.mode, SleepTimerMode.duration);
      expect(timerService.remaining.inSeconds, 1);

      // Wait for timer to expire
      await Future.delayed(const Duration(milliseconds: 1200));

      expect(pauseTriggered, isTrue);
      expect(timerService.isActive, isFalse);
      expect(timerService.remaining, Duration.zero);

      timerService.dispose();
    });

    test('2. End-of-track sleep timer triggers on track completion', () async {
      bool pauseTriggered = false;
      final timerService = SleepTimerService(
        onTimerExpired: () async {
          pauseTriggered = true;
        },
      );

      timerService.setEndOfTrack();
      expect(timerService.isEndOfTrack, isTrue);
      expect(timerService.isActive, isTrue);

      await timerService.onTrackCompleted();
      expect(pauseTriggered, isTrue);
      expect(timerService.isActive, isFalse);

      timerService.dispose();
    });

    test('3. Sleep timer cancel removes active timer', () {
      final timerService = SleepTimerService();
      timerService.startTimer(const Duration(minutes: 30));
      expect(timerService.isActive, isTrue);

      timerService.cancelTimer();
      expect(timerService.isActive, isFalse);
      expect(timerService.remaining, Duration.zero);

      timerService.dispose();
    });

    test('4. Playback speed adjustment updates PlayerStateNotifier', () async {
      final playerService = AudioPlayerService();
      final notifier = PlayerStateNotifier(playerService: playerService);

      expect(notifier.playbackSpeed, 1.0);

      await notifier.setPlaybackSpeed(1.5);
      expect(notifier.playbackSpeed, 1.5);

      await notifier.setPlaybackSpeed(0.75);
      expect(notifier.playbackSpeed, 0.75);

      notifier.dispose();
      await playerService.dispose();
    });

    test('5. Artwork cache size calculation and cache clearing', () async {
      final tempDir = Directory.systemTemp.createTempSync('melo_cache_test_');
      final cacheManager = ArtworkCacheManager(tempDir.path);

      expect(await cacheManager.getCacheSizeBytes(), 0);

      // Save a sample artwork
      final sampleBytes = List<int>.generate(2048, (i) => i % 256);
      final savedPath = await cacheManager.saveAlbumArtwork(
        99,
        ExtractedArtwork(mimeType: 'image/jpeg', bytes: Uint8List.fromList(sampleBytes)),
      );

      expect(savedPath, isNotNull);
      final size = await cacheManager.getCacheSizeBytes();
      expect(size, 2048);

      // Clear cache
      await cacheManager.clearAllCache();
      expect(await cacheManager.getCacheSizeBytes(), 0);

      tempDir.deleteSync(recursive: true);
    });

    test('6. Theme controller reactive state switching', () {
      final controller = ThemeController(initialMode: AppThemeMode.dark);
      expect(controller.themeMode, AppThemeMode.dark);
      expect(controller.flutterThemeMode, ThemeMode.dark);

      controller.setThemeMode(AppThemeMode.light);
      expect(controller.themeMode, AppThemeMode.light);
      expect(controller.flutterThemeMode, ThemeMode.light);

      controller.setThemeMode(AppThemeMode.amoled);
      expect(controller.themeMode, AppThemeMode.amoled);
      expect(controller.darkThemeData.scaffoldBackgroundColor, Colors.black);

      controller.setThemeMode(AppThemeMode.system);
      expect(controller.themeMode, AppThemeMode.system);
      expect(controller.flutterThemeMode, ThemeMode.system);
    });
  });
}
