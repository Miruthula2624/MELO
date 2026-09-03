import 'package:flutter/material.dart';
import 'core/theme/theme_controller.dart';
import 'data/local/app_database.dart';
import 'data/datasources/artwork_cache_manager.dart';
import 'data/datasources/audio_metadata_extractor_impl.dart';
import 'data/repositories/local_music_repository.dart';
import 'presentation/screens/main_navigation_screen.dart';
import 'presentation/state/player_state_notifier.dart';
import 'services/audio_player_service.dart';
import 'services/library_indexer_service.dart';
import 'services/sleep_timer_service.dart';
import 'services/sync_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final database = MeloLocalDatabase();
  final repository = LocalMusicRepository(database);
  final playerService = AudioPlayerService();
  final sleepTimerService = SleepTimerService(
    onTimerExpired: () async => await playerService.pause(),
  );

  final playerNotifier = PlayerStateNotifier(
    repository: repository,
    playerService: playerService,
    sleepTimerService: sleepTimerService,
  );

  final metadataExtractor = AudioMetadataExtractorImpl();
  final artworkCacheManager = ArtworkCacheManager();
  final indexerService = LibraryIndexerService(
    repository: repository,
    metadataExtractor: metadataExtractor,
    artworkCacheManager: artworkCacheManager,
  );

  final syncService = SyncService(
    repository: repository,
  );

  final themeController = ThemeController();

  runApp(MeloApp(
    repository: repository,
    playerNotifier: playerNotifier,
    indexerService: indexerService,
    syncService: syncService,
    themeController: themeController,
    cacheManager: artworkCacheManager,
  ));
}

/// MELO Root Mobile Application Widget
class MeloApp extends StatelessWidget {
  final LocalMusicRepository? repository;
  final PlayerStateNotifier? playerNotifier;
  final LibraryIndexerService? indexerService;
  final SyncService? syncService;
  final ThemeController? themeController;
  final ArtworkCacheManager? cacheManager;

  const MeloApp({
    super.key,
    this.repository,
    this.playerNotifier,
    this.indexerService,
    this.syncService,
    this.themeController,
    this.cacheManager,
  });

  @override
  Widget build(BuildContext context) {
    final ctrl = themeController;

    if (ctrl == null) {
      return MaterialApp(
        title: 'MELO',
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.dark,
        home: MainNavigationScreen(
          repository: repository,
          playerNotifier: playerNotifier,
          syncService: syncService,
          cacheManager: cacheManager,
          indexerService: indexerService,
          onScanRequested: (path) async {
            if (indexerService != null) {
              await indexerService!.scanDirectory(path);
            }
          },
        ),
      );
    }

    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        return MaterialApp(
          title: 'MELO',
          debugShowCheckedModeBanner: false,
          theme: ctrl.lightThemeData,
          darkTheme: ctrl.darkThemeData,
          themeMode: ctrl.flutterThemeMode,
          home: MainNavigationScreen(
            repository: repository,
            playerNotifier: playerNotifier,
            syncService: syncService,
            themeController: themeController,
            cacheManager: cacheManager,
            indexerService: indexerService,
            onScanRequested: (path) async {
              if (indexerService != null) {
                await indexerService!.scanDirectory(path);
              }
            },
          ),
        );
      },
    );
  }
}


