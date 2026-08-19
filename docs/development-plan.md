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

### Milestone 5: Local Audio Playback & Background Media Integration
- **Objective**: Implement direct local audio file playback using native device audio engines, background playback services, and lock screen media controls.
- **Deliverables**:
  - Mobile audio player service (`just_audio` / `audio_service`) configured for direct local filesystem playback.
  - Playback control bindings (play, pause, seek, skip next/previous, queue position).
  - Integration with native Android MediaSession and iOS MPNowPlayingInfoCenter for lock screen metadata and background controls.
- **Verification Criteria**:
  - Local audio files stream directly from device storage without stuttering or latency.
  - Playback continues seamlessly when the application is backgrounded or screen is locked.
  - Hardware media keys and lock screen controls accurately update playback state.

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

### Milestone 8: Verification, Performance Optimization & Release Packaging
- **Objective**: Conduct full end-to-end integration testing, mobile battery/memory performance audits, and release build creation.
- **Deliverables**:
  - Automated client and backend test suite.
  - Performance audit verifying low battery overhead, instant playback initiation, and 60fps UI performance under large local libraries (10,000+ tracks).
  - Production release packages for Android (APK/AAB) and iOS (IPA).
- **Verification Criteria**:
  - 100% test pass rate across unit and integration tests.
  - Android and iOS release packages compile cleanly without missing permissions or warnings.
