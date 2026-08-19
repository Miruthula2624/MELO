# MELO Milestone 3 Specification: Mobile Local Music Library & Metadata Architecture

## 1. Executive Summary & Scope Boundary

> [!IMPORTANT]
> **MILESTONE BOUNDARY NOTICE**: This document represents the **TECHNICAL SPECIFICATION AND DESIGN PHASE ONLY** for MELO Milestone 3. No Flutter application source code, Dart models, database migrations, metadata extraction packages, or platform permission code are to be implemented in this milestone.

This document specifies the mobile-first, local-first architecture for MELO's local music library management on Android and iOS. The local database will be powered by **Drift** (backed by SQLite on-device).

---

## 2. Mobile File Access Strategy

MELO accesses user-provided audio files directly on mobile devices without relying on legacy, broad storage permissions or background server processes.

### 2.1 Android File Access Strategy
- **Mechanism**: **Storage Access Framework (SAF)** via Document Trees (`openDocumentTree`) and Document Pickers.
- **Permission Persistence**: When a user selects a folder containing audio files, the application calls `takePersistableUriPermission()` to maintain read access across device reboots without re-prompting the user.
- **Privacy Alignment**: MELO avoids requesting legacy broad permissions like `READ_EXTERNAL_STORAGE` or `MANAGE_EXTERNAL_STORAGE`, staying compliant with modern Android Scoped Storage mandates.
- **URI Format**: File identifiers are stored as persistent Android Content URIs (`content://com.android.providers.media.documents/tree/...`).

### 2.2 iOS File Access Strategy
- **Mechanism**: **Document Picker API** (`UIDocumentPickerViewController`) allowing folder or file selection from Files app / local storage.
- **Security-Scoped URLs**: When accessing user-selected directories outside the app sandbox, the app uses security-scoped URLs (`startAccessingSecurityScopedResource()`).
- **Permission Persistence**: Persistent access is maintained by creating and saving **Security-Scoped Bookmarks** in local app preferences. Bookmarks are resolved upon app startup.

### 2.3 Handling Unavailable Files & Revoked Access
- **Detection**: During incremental scans or playback initiation, the app verifies URI access.
- **Graceful State**: If an SD card is unmounted, a folder is deleted, or permissions are revoked, affected tracks are **NOT deleted** from the local database. Instead, their `is_available` flag is set to `false` in the database.
- **UI Behavior**: Unavailable tracks remain in playlists/history but are rendered grayed out with a visual warning icon and are skipped during queue playback. If the file location becomes accessible again, `is_available` is restored to `true`.

---

## 3. Local Database Schema (Drift / SQLite)

The mobile local database uses **Drift** (a reactive persistence library for Dart & Flutter, built on SQLite). 

### 3.1 Table Definitions & Schema

```
 +------------------+       +------------------+       +-------------------+
 |     Artists      |       |      Albums      |       |      Tracks       |
 +------------------+       +------------------+       +-------------------+
 | id (PK)          | <---+ | id (PK)          | <---+ | id (PK)           |
 | name (UQ, IDX)   |     | | title (IDX)      |     | | title (IDX)       |
 | bio              |     | | release_year     |     | | uri_path (UQ,IDX|
 | image_path       |     | | cover_art_path   |     | | track_number    |
 +------------------+     | | artist_id (FK) --+     | | duration_ms     |
                          +--------------------+     | | format          |
                                                     | | bitrate         |
                                                     | | file_size       |
                                                     | | last_modified   |
                                                     | | is_available    |
                                                     | | artist_id (FK) -+
                                                     | | album_id (FK) --+
                                                     +-------------------+
```

#### 1. Table: `artists`
- `id`: Integer, Primary Key, Auto-increment.
- `name`: Text, Not Null, Unique, Indexed (Primary display name).
- `bio`: Text, Nullable (Optional artist biography).
- `image_path`: Text, Nullable (Local image file path for artist avatar).

#### 2. Table: `albums`
- `id`: Integer, Primary Key, Auto-increment.
- `title`: Text, Not Null, Indexed (Album title).
- `release_year`: Integer, Nullable (Release year).
- `cover_art_path`: Text, Nullable (Local image file path for album art).
- `artist_id`: Integer, Nullable, Foreign Key -> `artists.id` (ON DELETE SET NULL), Indexed.

#### 3. Table: `tracks`
- `id`: Integer, Primary Key, Auto-increment.
- `title`: Text, Not Null, Indexed (Track title).
- `uri_path`: Text, Not Null, Unique, Indexed (Persistent Content URI / File Path).
- `track_number`: Integer, Nullable (Track number in album).
- `duration_ms`: Integer, Nullable (Duration in milliseconds).
- `format`: Text, Nullable (File codec/container format: e.g. `mp3`, `flac`, `aac`, `wav`).
- `bitrate`: Integer, Nullable (Bitrate in kbps).
- `file_size`: Integer, Not Null (File size in bytes, used for fast change detection).
- `last_modified`: DateTime, Not Null (File modification timestamp, used for change detection).
- `is_available`: Boolean, Not Null, Default `true` (Availability indicator).
- `artist_id`: Integer, Nullable, Foreign Key -> `artists.id` (ON DELETE SET NULL), Indexed.
- `album_id`: Integer, Nullable, Foreign Key -> `albums.id` (ON DELETE SET NULL), Indexed.

#### 4. Table: `playlists`
- `id`: Integer, Primary Key, Auto-increment.
- `name`: Text, Not Null, Indexed (Playlist display name).
- `description`: Text, Nullable (Optional description).
- `created_at`: DateTime, Not Null (Creation timestamp).
- `updated_at`: DateTime, Not Null (Last modification timestamp).

#### 5. Table: `playlist_tracks`
- `playlist_id`: Integer, Not Null, Foreign Key -> `playlists.id` (ON DELETE CASCADE).
- `track_id`: Integer, Not Null, Foreign Key -> `tracks.id` (ON DELETE CASCADE).
- `position`: Integer, Not Null (Ordering index of track in playlist).
- **Primary Key**: Composite (`playlist_id`, `track_id`).
- **Indexes**: `playlist_id`, `track_id`.

#### 6. Table: `favorites`
- `id`: Integer, Primary Key, Auto-increment.
- `track_id`: Integer, Not Null, Unique, Foreign Key -> `tracks.id` (ON DELETE CASCADE), Indexed.
- `created_at`: DateTime, Not Null (Timestamp when marked as favorite).

#### 7. Table: `play_history`
- `id`: Integer, Primary Key, Auto-increment.
- `track_id`: Integer, Not Null, Foreign Key -> `tracks.id` (ON DELETE CASCADE), Indexed.
- `played_at`: DateTime, Not Null, Indexed (Timestamp of playback event).
- `completion_percentage`: Real, Not Null, Default `1.0` (Ratio of track listened to before skip).

---

### 3.2 Comparison: Drift Local Mobile Models vs Python SQLModel Backend Models

| Aspect | Mobile Drift Database Models (Primary) | Python SQLModel Backend Models (Optional) |
| :--- | :--- | :--- |
| **Location** | On-device embedded SQLite (Android/iOS) | Standalone server SQLite (`melo.db`) |
| **File Identification**| Direct Content URIs & local file paths | Relative library server paths |
| **Availability Tracking**| `is_available` flag for physical storage state | Server library path existence |
| **Play History** | Detailed local device playback events & timestamps | Aggregated cross-device play stats |
| **Data Types** | Dart-compatible SQLite types (`int`, `text`, `real`, `datetime`) | Python Pydantic / SQLAlchemy types |
| **Role** | **Single source of truth for mobile UI & playback** | Optional remote backup & sync repository |

---

## 4. Metadata Extraction Abstraction

To ensure vendor independence, local metadata extraction is defined via an abstract interface layer. No specific Flutter package is selected or locked in at this stage.

### 4.1 Abstract Interface Definition

```
+-------------------------------------------------------------------------+
|                       LocalMetadataExtractor (Interface)                |
+-------------------------------------------------------------------------+
| + extractMetadata(uri: String): Future<AudioFileMetadata>               |
| + extractArtwork(uri: String): Future<ExtractedArtwork?>                |
+-------------------------------------------------------------------------+
                                    ^
                                    | Implements
+-----------------------------------+-------------------------------------+
|                  Concrete Platform Extractor Wrapper                   |
+-------------------------------------------------------------------------+
```

### 4.2 Data Models

#### `AudioFileMetadata` (Value Object)
- `title`: String?
- `artist`: String?
- `album`: String?
- `trackNumber`: int?
- `discNumber`: int?
- `durationMs`: int?
- `year`: int?
- `genre`: String?
- `bitrate`: int?
- `format`: String?
- `hasEmbeddedArtwork`: bool

#### `ExtractedArtwork` (Value Object)
- `mimeType`: String (e.g. `image/jpeg`, `image/png`)
- `bytes`: List<int> / Uint8List (Raw byte payload)

### 4.3 Fallback & Error Handling Rules
- **Missing Title**: If no ID3/metadata title tag exists, the extractor falls back to the clean file name (excluding extension).
- **Missing Artist**: Default string `"Unknown Artist"`.
- **Missing Album**: Default string `"Unknown Album"`.
- **Artwork Handling**: Embedded artwork is extracted once during indexing, saved as a compressed JPEG file in the application's local cache directory (`/app_data/covers/<album_id>.jpg`), and referenced by `cover_art_path` in the `albums` table. Raw artwork binary bytes are **never** stored directly inside the SQLite database to prevent database inflation.
- **Corrupt / Malformed Files**: If metadata extraction fails due to file corruption, the extractor returns a fallback object populated with file system information (file name as title, `Unknown Artist`) and flags the error in scan logs without throwing an unhandled exception.

---

## 5. Library Indexing Engine Architecture

The indexing engine runs locally on the device to scan user-selected directories and update the Drift database.

```
                  +-----------------------------------+
                  |   User Selects Directory (SAF)    |
                  +-----------------------------------+
                                    |
                                    v
                  +-----------------------------------+
                  |   List Files in Target Directory  |
                  +-----------------------------------+
                                    |
                                    v
              +-------------------------------------------+
              | For Each Audio File (MP3, FLAC, AAC, WAV) |
              +-------------------------------------------+
                                    |
           +------------------------+------------------------+
           |                                                 |
[URI match in DB?]                                    [New File URI]
           |                                                 |
           v                                                 v
  +------------------+                            +--------------------+
  | Check File Size  |                            | Extract Metadata   |
  | & Last Modified  |                            | via Interface      |
  +------------------+                            +--------------------+
    |              |                                         |
[Modified]    [Unchanged]                                    v
    |              |                              +--------------------+
    v              v                              | Insert Artist,     |
+---------+   +----------+                        | Album, & Track     |
|Re-index |   | Keep DB  |                        | into Drift DB      |
|& Update |   | Record   |                        +--------------------+
+---------+   +----------+
```

### 5.1 Scanning Algorithms

#### 1. First Scan (Full Indexing)
1. Recursively traverse user-selected folder URIs.
2. Filter files by supported audio extensions (`.mp3`, `.flac`, `.m4a`, `.aac`, `.wav`, `.ogg`).
3. For each file, extract metadata via `LocalMetadataExtractor`.
4. Batch-insert/resolve `artists` (find or create by name).
5. Batch-insert/resolve `albums` (find or create by title + artist_id).
6. Save extracted cover art to local app cache folder.
7. Insert records into `tracks` in a single database transaction.

#### 2. Incremental Scan (Fast Re-scan)
1. Query all existing `tracks` for the scanned directory from Drift DB into a local memory map: `uri_path -> (file_size, last_modified, id)`.
2. Traverse filesystem and retrieve current file list with `(uri_path, file_size, last_modified)`.
3. **New Files**: Files in filesystem but not in DB memory map -> Extract metadata and INSERT.
4. **Modified Files**: Files where `uri_path` matches but `file_size` or `last_modified` differs -> Re-extract metadata and UPDATE track record.
5. **Removed / Inaccessible Files**: Files in DB memory map but missing from filesystem -> Update `is_available = false`.
6. **Restored Files**: Files previously marked `is_available = false` that reappear -> Update `is_available = true`.

#### 3. Deduplication & Identity Tracking
- **Primary Identity**: `uri_path` (Unique index).
- **Secondary Deduplication**: Combination of `(title, artist_name, duration_ms)`. If a file with an identical metadata fingerprint is discovered at a different URI, it is flagged as a duplicate to prevent multi-entry library clutter.

#### 4. Cache Invalidation
- When an album or track is deleted or updated, associated cover art files in `/app_data/covers/` are checked for remaining references. Orphaned cover art files are deleted asynchronously.

---

## 6. Offline-First Principles

1. **Zero Network Dependency**: Core operations—scanning, metadata extraction, database queries, search, playlist management, queue management, and audio playback—operate 100% offline.
2. **Airplane Mode Resilience**: Disabling network interfaces (Wi-Fi, Cellular) produces zero error dialogs or functionality loss.
3. **Optional Service Layer Boundary**: The Python FastAPI backend (`melo_backend`) remains strictly optional. The app never waits for or blocks on network calls to FastAPI during local library operations.

---

## 7. Error Handling Matrix

| Error Scenario | Root Cause | System Recovery Strategy |
| :--- | :--- | :--- |
| **Inaccessible File** | Revoked SAF permission or removed SD card | Mark `is_available = false` in DB. Skip track during queue playback; show grayed-out UI state. |
| **Unsupported Codec** | Obsolete or non-standard audio container | Log warning; create track record with `format="unsupported"`, skip playback gracefully. |
| **Corrupt Audio File** | Truncated file or bad headers | Fallback to file name as title; set duration to 0. Log non-fatal error during scan. |
| **Missing ID3 Tags** | Raw audio file without tags | Auto-generate fallback metadata using clean file name and `"Unknown Artist"` / `"Unknown Album"`. |
| **Duplicate Files** | Copy of same track in another folder | Group duplicate URIs or register single primary track entry based on user setting. |
| **Deleted Directory** | User removed folder from device | Mark all contained track URIs as `is_available = false` during incremental scan. |
| **Permission Revoked** | User revoked folder access in OS Settings | Prompt user cleanly with "Re-authorize Folder" UI action button; preserve existing DB metadata. |

---

## 8. Milestone Boundary Statement

> [!IMPORTANT]
> **COMPLETION OF MILESTONE 3 SPECIFICATION**: Milestone 3 is strictly a design specification phase. No Dart code, Flutter packages, backend code modifications, or device implementations have been performed. All implementation tasks belong to Milestone 4 and beyond.
