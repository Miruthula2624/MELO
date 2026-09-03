# MELO Development Plan (Revised - Mobile-First / Local-First)

## 1. Overview

This document outlines the phased development roadmap for **MELO**, a mobile-first, local-first personal music application. 

The application architecture prioritizes complete independence on mobile devices (Android and iOS) for local music scanning, metadata storage, and direct media playback. The Python FastAPI backend (built in Milestone 2) serves as an optional service layer for cross-device sync and future cloud features.

---

## 2. Milestones Roadmap

### Milestone 1: Repository Foundation & Architecture Baseline [COMPLETED]
- **Objective**: Establish the project directory structure, repository setup, and architecture documentation.
- **Deliverables**: Root project layout, architecture docs (`docs/architecture.md`), development plan (`docs/development-plan.md`), and `README.md`.
- **Verification**: Documentation created and established.

---

### Milestone 2: Backend Framework & Optional Service Layer Foundation [COMPLETED]
- **Objective**: Set up the Python FastAPI backend, SQLite database using SQLModel, health endpoint, and unit tests as the optional cloud/sync service layer.
- **Deliverables**: FastAPI app in `melo_backend/`, `GET /health` (HTTP 200 `{"status": "healthy"}`), SQLModel database models, SQLite initializer, pytest test suite.
- **Verification**: 100% test pass rate (3/3 tests passed) and Uvicorn server HTTP health check verified.

---

### Milestone 3: Mobile Local Music Library & Metadata Architecture [COMPLETED - SPECIFICATION PHASE]
- **Objective**: Establish the specification for mobile local music storage (using **Drift** on SQLite), platform file access strategies (Android SAF / iOS Security-Scoped Bookmarks), abstract metadata extraction interface, and local library indexing engine.
- **Deliverables**:
  - Comprehensive specification document: **[docs/milestone-3-local-library.md](file:///c:/Users/ELCOT/OneDrive/Desktop/PersonalMusicApp/docs/milestone-3-local-library.md)**.
  - Mobile file permission & persistent access strategy for Android and iOS.
  - Drift / SQLite database schema (`artists`, `albums`, `tracks`, `playlists`, `playlist_tracks`, `favorites`, `play_history`) with key mappings, index definitions, and schema comparison table.
  - Abstract `LocalMetadataExtractor` interface design, fallback rules, cover art caching policy (`/app_data/covers/`), and malformed file handling.
  - Library indexing engine algorithms (first scan, incremental scan using `uri_path` + `file_size` + `last_modified`, deduplication, missing file handling via `is_available`).
  - Offline-first boundary specification and comprehensive error handling matrix.
- **Verification Criteria**:
  - Specification document fully details all 7 required core architectural topics.
  - Zero code implementation executed in accordance with milestone boundaries.

---

### Milestone 4: Flutter Mobile Client Bootstrap & UI Foundation
- **Objective**: Initialize the Flutter project (`melo_mobile`) and build core player and library UI components.
- **Deliverables**:
  - Flutter app bootstrap and directory layout setup.
  - Theme system (light/dark modern design system).
  - UI screens: Library View, Track List, Album Grid, Artist View, Now Playing Bar, Player View, Queue View.
  - Navigation shell (Bottom Navigation Bar / Drawer).
- **Verification Criteria**:
  - App builds and renders UI views cleanly on Android and iOS simulators/devices.
  - Navigation between player and library views operates smoothly.

---

### Milestone 7: Local Audio Playback & Background Media Integration [COMPLETED]
- **Objective**: Implement direct local audio file playback using native device audio engines (`just_audio` / `audio_service`), background playback services, reactive player state management, queue reordering, and lock screen media controls.
- **Deliverables**:
  - `AudioPlayerService` wrapping `just_audio` supporting `file://` and Android `content://` URIs.
  - `MeloBackgroundAudioHandler` extending `audio_service` for OS notification media controls and lock screen metadata (`MediaItem`).
  - `PlayerStateNotifier` managing active track, queue, playback state, progress, shuffle mode, repeat mode (`off`, `one`, `all`), and automatic play history logging (>80% listened).
  - UI player bindings in `PlayerScreen`, `NowPlayingBar`, `TracksScreen`, `QueueScreen`, and `MainNavigationScreen`.
  - Comprehensive unit test suite (`test/audio_player_service_test.dart`).
- **Verification Criteria**:
  - `flutter analyze`: 0 issues found.
  - `flutter test`: 100% pass rate (19/19 tests passed).

---

### Milestone 6: Mobile Local Library Scanning, Metadata Extraction & Indexing Engine [COMPLETED]
- **Objective**: Implement local audio file scanning, audio metadata tag extraction, embedded cover artwork caching, incremental library indexing engine (populating Drift DB), and binding real library data to the Flutter UI screens.
- **Deliverables**:
  - Abstract `LocalMetadataExtractor` interface (`extractMetadata`, `extractArtwork`) with `AudioFileMetadata` and `ExtractedArtwork` value objects.
  - Concrete `AudioMetadataExtractorImpl` using `metadata_god` for tag parsing with robust fallbacks.
  - `ArtworkCacheManager` handling embedded cover art storage at `/app_data/covers/<album_id>.jpg` and orphan cleanup.
  - `LibraryIndexerService` implementing first scan, incremental scan (`uri_path` + `file_size` + `last_modified`), deduplication, and missing file availability flagging (`is_available = false`).
  - Updated UI screens (`LibraryScreen`, `TracksScreen`, `AlbumsScreen`, `ArtistsScreen`) reading real indexed data from Drift database.
  - Unit test suite (`test/metadata_extractor_test.dart` and `test/library_indexer_test.dart`).
- **Verification Criteria**:
  - `flutter analyze`: 0 issues found.
  - `flutter test`: 100% pass rate (14/14 tests passed).

---

### Milestone 7: Optional Backend Integration & Cross-Device Sync
- **Objective**: Connect the Flutter client to the optional Python FastAPI backend (`melo_backend`) for optional cloud sync, playlist backup, and statistics.
- **Deliverables**:
  - Optional sync manager in Flutter mobile app.
  - API client communicating with FastAPI endpoints for syncing playlist backups and play counts.
  - Graceful fallback ensuring playback and library functionality remain 100% operational when backend is unreachable or offline.
- **Verification Criteria**:
  - Mobile client successfully syncs playlist data with optional FastAPI backend when connected.
  - Complete server disconnection produces zero degradation of local playback capabilities.

---

### Milestone 8: Verification, Performance Optimization & Release Packaging [COMPLETED]
- **Objective**: Conduct full end-to-end integration testing, performance audits, large-library benchmarking, and production release build creation.
- **Deliverables**:
  - `LocalMusicRepository` reactive watch streams (`watchAllTracks()`, `watchAllAlbums()`, `watchAllArtists()`) and SQLite `transaction` batching.
  - `LibraryIndexerService` bulk indexing wrapped in atomic SQLite transactions.
  - Reactive `StreamBuilder` UI bindings in `TracksScreen`, `AlbumsScreen`, and `ArtistsScreen` with fixed `itemExtent: 72.0` layout optimizations.
  - Comprehensive large-library benchmark suite (`test/large_library_benchmark_test.dart`) verifying 1,000+ tracks insertion, query, queue setup, reorder, and shuffle generation.
  - Background audio background mode (`UIBackgroundModes` -> `audio`) configured in iOS `Info.plist`.
  - Production release Android APK (`app-release.apk`).
- **Verification Criteria**:
  - `flutter analyze`: 0 issues found (ran in 40.4s).
  - `flutter test`: 100% pass rate (20/20 tests passed).
  - `pytest` (backend): 100% pass rate (3/3 tests passed).
  - Android Release Build: `build\app\outputs\flutter-apk\app-release.apk` (59.2MB) built cleanly.

---

### Milestone 9: Local Playlists, Favorites & Offline Search Management [COMPLETED]
- **Objective**: Deliver complete on-device playlist creation, track addition/reordering/deletion, favorites management, and real-time offline library search, fully connecting the local Drift SQLite database to the Flutter mobile UI.
- **Deliverables**:
  - `LocalMusicRepository` reactive playlist, favorites, and search methods (`watchAllPlaylists()`, `watchPlaylistTracks()`, `watchFavoriteTracks()`, `watchIsFavorite()`, `deletePlaylist()`, `renamePlaylist()`, `removeTrackFromPlaylist()`, `reorderPlaylistTracks()`, `searchLibrary()`).
  - Reactive `PlaylistsScreen` displaying real Drift-backed user playlists and pinned "Favorites" smart playlist with live track counts.
  - `PlaylistDetailScreen` with playback initiation (Play / Shuffle), track removal, and drag-and-drop track reordering.
  - `PlaylistActionDialogs` for creating, renaming, deleting playlists, and adding tracks to playlists.
  - Reactive Heart/Favorite button and "Add to Playlist" action in `PlayerScreen` and `TrackTile` action bottom sheets.
  - Offline `SearchScreen` providing instantaneous, case-insensitive querying across tracks, artists, albums, and playlists.
  - Unit and integration test suite (`test/playlist_and_favorites_test.dart`) covering playlist CRUD, favorites reactive stream, library search, and queue loading.
- **Verification Criteria**:
  - `flutter analyze`: 0 issues found.
  - `flutter test`: 100% pass rate (29/29 tests passed).
  - `pytest` (backend): 100% pass rate (3/3 tests passed).

---

### Milestone 10: Optional Backend Integration & Cross-Device Sync [COMPLETED]
- **Objective**: Connect the Flutter mobile client to the optional Python FastAPI backend (`melo_backend`) for optional cloud sync, playlist backup, and playback statistics with strict offline-first resilience.
- **Deliverables**:
  - FastAPI sync router (`melo_backend/app/api/v1/sync.py`) supporting `/api/v1/sync/push`, `/api/v1/sync/pull`, and `/api/v1/sync/status`.
  - Pydantic validation schemas (`melo_backend/app/schemas/sync.py`) and SQLModel sync service (`melo_backend/app/services/sync_service.py`).
  - Backend pytest test suite (`melo_backend/tests/test_sync.py`).
  - Mobile REST API Client (`melo_mobile/lib/data/datasources/remote_api_client.dart`) with 5-second timeout and connection failure handling.
  - Mobile `SyncService` (`melo_mobile/lib/services/sync_service.dart`) managing push/pull synchronization and reactive state.
  - `SettingsScreen` (`melo_mobile/lib/presentation/screens/settings_screen.dart`) integrated into bottom navigation for server URL configuration, connection testing, and manual sync triggers.
  - Mobile unit test suite (`melo_mobile/test/sync_service_test.dart`).
- **Verification Criteria**:
  - FastAPI sync endpoints handle valid and malformed payloads accurately.
  - Mobile client handles server connection failures, timeouts, and network drops gracefully without crashing or degrading local playback.

---

### Milestone 11: Album & Artist Detail Navigation, Play History & Listening Statistics
- **Objective**: Deliver complete mobile library navigation hierarchy with dedicated Album Detail and Artist Detail screens, along with on-device playback history exploration powered by the Drift `play_history` table.
- **Deliverables**:
  - `LocalMusicRepository` queries: `watchTracksByAlbum(albumId)` (ordered by `trackNumber ASC`), `watchTracksByArtist(artistId)`, `watchRecentHistoryWithTracks()`, `watchRecentHistory()`, and `clearHistory()`.
  - `AlbumDetailScreen` (`lib/presentation/screens/album_detail_screen.dart`) with cover artwork banner, album metadata, Play/Shuffle queue loading, and track action bottom sheet.
  - `ArtistDetailScreen` (`lib/presentation/screens/artist_detail_screen.dart`) with artist avatar, bio, discography albums list, and all artist songs with Play/Shuffle actions.
  - `HistoryScreen` (`lib/presentation/screens/history_screen.dart`) with recent playback event list, completion percentages, replay tap triggers, and "Clear History" action.
  - Navigation integrations across `AlbumsScreen`, `ArtistsScreen`, `SearchScreen`, and `LibraryScreen`.
  - Unit and integration test suite (`test/album_artist_detail_test.dart`) verifying track ordering, artist associations, album queue loading, and history management.

---

### Milestone 12: Advanced Playback Controls, Sleep Timer, Theme & Storage Management, and Final Production Release
- **Objective**: Finalize the MELO local music player with user-requested playback enhancements (Sleep Timer, playback speed controls), customizable appearance settings (System, Light, Dark, AMOLED Pure Black), storage and artwork cache management tools, and comprehensive final release verification.
- **Deliverables**:
  - `SleepTimerService` (`lib/services/sleep_timer_service.dart`) supporting 15m, 30m, 45m, 60m countdown presets, custom duration, and end-of-track sleep triggers.
  - `SleepTimerDialog` (`lib/presentation/widgets/sleep_timer_dialog.dart`) and `PlaybackSpeedDialog` (`lib/presentation/widgets/playback_speed_dialog.dart`).
  - Speed adjustments (0.5x to 2.0x) integrated through `AudioPlayerService.setSpeed()` and `PlayerStateNotifier`.
  - Sleep timer and playback speed action buttons in `PlayerScreen`.
  - `ThemeController` (`lib/core/theme/theme_controller.dart`) and `AppTheme.amoledTheme` supporting live runtime theme switching across System, Light, Dark, and AMOLED Black.
  - `SettingsScreen` extended with Theme Selection card, Storage & Library metrics card (disk cache size calculation, total library counts), and one-tap "Clear Artwork Cache" action.
  - Unit test suite (`test/sleep_timer_and_settings_test.dart`) verifying countdown expiration, end-of-track triggers, speed modulation, cache clearing, and theme switching.





