# MELO System Architecture (Revised - Mobile-First / Local-First)

## 1. Executive Summary

**MELO** is a **mobile-first, local-first** personal music application for Android and iOS devices.

The core design principle of MELO is total independence for primary playback: **users can listen to their locally stored audio files directly on their mobile device without requiring a running server, desktop computer, or Python backend.** 

The Python FastAPI backend acts strictly as an **optional service layer** for optional capabilities such as cross-device synchronization, cloud backup, recommendation engines, and remote access.

For detailed local library, mobile file access, Drift database schema, and metadata parsing specifications, see **[docs/milestone-3-local-library.md](file:///c:/Users/ELCOT/OneDrive/Desktop/PersonalMusicApp/docs/milestone-3-local-library.md)**.

---

## 2. Dual-Layer Architecture

MELO is structured around two distinct operational layers:

```
================================================================================
                           PRIMARY ARCHITECTURE 
                 (Mobile-First / Local-First - Fully Autonomous)
================================================================================

 +----------------------------------------------------------------------------+
 |                              MELO Mobile Client                            |
 |                               (Flutter / Dart)                             |
 |                                                                            |
 |   +----------------------+   +---------------------+   +---------------+  |
 |   | Local UI & Player    | < | State & Queue Mgmt  | < | Search & Query|  |
 |   +----------------------+   +---------------------+   +---------------+  |
 |              |                          |                      |           |
 |              v                          v                      v           |
 |   +----------------------+   +-----------------------------------------+  |
 |   | Local Audio Service  |   | Device Storage & Local Metadata Engine  |  |
 |   | (just_audio / Native)|   | (Metadata extraction from local audio)  |  |
 |   +----------------------+   +-----------------------------------------+  |
 |              |                                  |                          |
 |              v                                  v                          |
 |   +----------------------+   +-----------------------------------------+  |
 |   | Device Audio Engine  |   | Mobile Local Database                   |  |
 |   | (Android/iOS Codecs) |   | (Drift / SQLite on device)              |  |
 |   +----------------------+   +-----------------------------------------+  |
 |              |                                                             |
 |              v                                                             |
 |   +----------------------+                                                 |
 |   | Hardware Speaker/Jack|                                                 |
 |   +----------------------+                                                 |
 +----------------------------------------------------------------------------+


================================================================================
                          OPTIONAL SERVICE ARCHITECTURE
                (Python / FastAPI Backend - Sync & Cloud Layer)
================================================================================

 +------------------------+                   +-------------------------------+
 |  MELO Mobile Client    | <--- REST API ---> |     MELO Backend Service      |
 |   (Sync Adapter)       |   (HTTP / JSON)   |       (Python / FastAPI)      |
 +------------------------+                   |                               |
                                              |  - Cross-device sync          |
                                              |  - Cloud metadata / backup    |
                                              |  - Recommendation processing  |
                                              |  - Remote access (future)     |
                                              +---------------+---------------+
                                                              |
                                                              v
                                              +-------------------------------+
                                              |   Backend SQLite Database     |
                                              +-------------------------------+
```

---

## 3. Component Responsibilities

### 3.1 Primary Component: Flutter Mobile Client (`melo_mobile`)
The Flutter client is the self-contained, standalone application core.

- **Local Media Playback**: Direct playback of local audio files stored on the device filesystem (MP3, FLAC, AAC, WAV, etc.) using native OS audio codecs via `just_audio` / `audio_service`.
- **Local Metadata Extraction**: Parsing ID3 / audio tags directly from local device storage using abstract `LocalMetadataExtractor` interfaces.
- **Local Database (Drift / SQLite)**: Managing on-device SQLite database storing tracks, albums, artists, local playlists, playback queues, play counts, favorites, and play history using **Drift**.
- **Background & Lock Screen Playback**: Full integration with native Android MediaSession and iOS MPNowPlayingInfoCenter for lock screen controls, notification actions, and headset key listeners.
- **UI & Presentation**: Modern UI with dark/light mode, full playback controls, queue management, local playlist editor, and offline-first search.
- **Optional Service Client**: Background sync worker that periodically or on-demand synchronizes play counts, playlists, and settings with the optional Python backend when connected.

### 3.2 Optional Component: Python Backend Service (`melo_backend`)
The backend service (implemented in Milestone 2) is **not required for local playback** and operates purely as an optional cloud/sync extension.

- **Sync API Endpoints**: Synchronizing user playlists, favorites, and play statistics across multiple mobile devices.
- **Cloud Backup**: Storing backup snapshots of user library metadata and playlist configurations.
- **Advanced Processing**: Serving optional recommendation algorithms, audio analysis, or multi-device remote library functionality in future phases.

---

## 4. Database Architecture & Separation

Database responsibilities are cleanly decoupled between the device (Drift) and optional backend (SQLModel):

| Data Category | Primary Mobile Local Database (Drift / SQLite) | Optional Backend Database (`melo.db`) |
| :--- | :--- | :--- |
| **Local File Paths** | Absolute local device paths / Content URIs | Optional remote file mappings |
| **Track Metadata** | Full local metadata parsed from device files | Cached cloud catalog / synced metadata |
| **Playlists** | Primary local playlists created on device | Synced playlist backups across devices |
| **Play History & Stats**| Real-time local play counts, last played, favorites | Aggregated cross-device play statistics |
| **User Settings** | Device UI preferences, local playback settings | Account profile & sync configuration |

For exact Drift table schemas (`artists`, `albums`, `tracks`, `playlists`, `playlist_tracks`, `favorites`, `play_history`), see **[docs/milestone-3-local-library.md](file:///c:/Users/ELCOT/OneDrive/Desktop/PersonalMusicApp/docs/milestone-3-local-library.md)**.

---

## 5. Audio Playback & Media Demarcation

1. **Zero Network Overhead for Local Music**: Audio playback reads directly from device storage to native audio buffers. No HTTP streaming or server connections are needed to play local music.
2. **Offline-First Resilience**: Airplane mode or absence of internet connection has zero impact on core playback, library browsing, playlists, or search.
3. **Optional Remote Streaming**: If remote home-server streaming is introduced in future versions, it will be treated as an additive, secondary source.

---

## 6. Planned Folder Structure

```
MELO/
├── README.md
├── docs/
│   ├── architecture.md
│   ├── development-plan.md
│   └── milestone-3-local-library.md
├── melo_backend/                   # OPTIONAL Service Layer (Milestone 2 baseline)
└── melo_mobile/                    # PRIMARY Mobile Application Core
```
