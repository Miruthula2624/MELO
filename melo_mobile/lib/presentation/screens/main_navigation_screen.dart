import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/theme_controller.dart';
import '../../data/datasources/artwork_cache_manager.dart';
import '../../data/repositories/local_music_repository.dart';
import '../../services/library_indexer_service.dart';
import '../../services/sync_service.dart';
import '../state/player_state_notifier.dart';
import '../widgets/now_playing_bar.dart';
import 'library_screen.dart';
import 'player_screen.dart';
import 'playlists_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';

/// Main navigation screen hosting bottom tabs and persistent Now Playing bar.
class MainNavigationScreen extends StatefulWidget {
  final LocalMusicRepository? repository;
  final PlayerStateNotifier? playerNotifier;
  final SyncService? syncService;
  final ThemeController? themeController;
  final ArtworkCacheManager? cacheManager;
  final LibraryIndexerService? indexerService;
  final Function(String path)? onScanRequested;

  const MainNavigationScreen({
    super.key,
    this.repository,
    this.playerNotifier,
    this.syncService,
    this.themeController,
    this.cacheManager,
    this.indexerService,
    this.onScanRequested,
  });

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  void _openPlayerScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => PlayerScreen(notifier: widget.playerNotifier),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      LibraryScreen(
        repository: widget.repository,
        playerNotifier: widget.playerNotifier,
        indexerService: widget.indexerService,
        onScanRequested: widget.onScanRequested,
      ),
      PlaylistsScreen(
        repository: widget.repository,
        playerNotifier: widget.playerNotifier,
      ),
      SearchScreen(
        repository: widget.repository,
        playerNotifier: widget.playerNotifier,
      ),
      SettingsScreen(
        syncService: widget.syncService,
        themeController: widget.themeController,
        cacheManager: widget.cacheManager,
        repository: widget.repository,
      ),
    ];

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: _currentIndex,
            children: screens,
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: NowPlayingBar(
                notifier: widget.playerNotifier,
                onTap: _openPlayerScreen,
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F0B1C) : Colors.white,
          border: Border(
            top: BorderSide(
              color: isDark ? const Color(0x1AFFFFFF) : const Color(0x12000000),
              width: 1,
            ),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          backgroundColor: Colors.transparent,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: const Color(0xFF8E84A3),
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11),
          unselectedLabelStyle: const TextStyle(fontSize: 11),
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.music_note_rounded),
              activeIcon: Icon(Icons.music_note_rounded, color: AppColors.primary),
              label: 'Library',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.queue_music_rounded),
              activeIcon: Icon(Icons.queue_music_rounded, color: AppColors.primary),
              label: 'Playlists',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.search_rounded),
              activeIcon: Icon(Icons.search_rounded, color: AppColors.primary),
              label: 'Search',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.tune_rounded),
              activeIcon: Icon(Icons.tune_rounded, color: AppColors.primary),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}
