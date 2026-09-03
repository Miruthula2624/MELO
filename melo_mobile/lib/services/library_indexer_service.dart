import 'dart:io';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../data/datasources/artwork_cache_manager.dart';
import '../data/datasources/local_metadata_extractor.dart';
import '../data/local/app_database.dart';
import '../data/repositories/local_music_repository.dart';

/// Indexing result summary report.
class IndexingResult {
  final int totalScanned;
  final int newTracksAdded;
  final int tracksUpdated;
  final int unavailableMarked;

  const IndexingResult({
    required this.totalScanned,
    required this.newTracksAdded,
    required this.tracksUpdated,
    required this.unavailableMarked,
  });
}

/// Service implementing local music library scanning, metadata parsing, and incremental indexing.
class LibraryIndexerService {
  static const Set<String> _supportedExtensions = {
    'mp3',
    'flac',
    'm4a',
    'aac',
    'wav',
    'ogg',
  };

  final LocalMusicRepository repository;
  final LocalMetadataExtractor metadataExtractor;
  final ArtworkCacheManager artworkCacheManager;

  LibraryIndexerService({
    required this.repository,
    required this.metadataExtractor,
    required this.artworkCacheManager,
  });

  /// Requests runtime audio/storage permission across Android versions.
  Future<bool> requestStoragePermission() async {
    if (!Platform.isAndroid && !Platform.isIOS) return true;

    // Check Android 13+ audio permission
    var audioStatus = await Permission.audio.status;
    if (audioStatus.isGranted) return true;

    // Check storage permission for Android <= 12
    var storageStatus = await Permission.storage.status;
    if (storageStatus.isGranted) return true;

    // Request permissions
    final audioResult = await Permission.audio.request();
    if (audioResult.isGranted) return true;

    final storageResult = await Permission.storage.request();
    return storageResult.isGranted;
  }

  /// Discovers standard music directories commonly used on Android and iOS.
  Future<List<String>> getStandardMusicDirectories() async {
    final paths = <String>[];

    if (Platform.isAndroid) {
      const androidPaths = [
        '/storage/emulated/0/Music',
        '/storage/emulated/0/Download',
        '/storage/emulated/0/Audiobooks',
        '/storage/emulated/0/Podcasts',
        '/storage/emulated/0/Recordings',
        '/storage/emulated/0/Audio',
        '/sdcard/Music',
        '/sdcard/Download',
      ];
      for (final p in androidPaths) {
        if (Directory(p).existsSync()) {
          paths.add(p);
        }
      }

      try {
        final extDirs = await getExternalStorageDirectories(type: StorageDirectory.music);
        if (extDirs != null) {
          for (final d in extDirs) {
            if (await d.exists() && !paths.contains(d.path)) {
              paths.add(d.path);
            }
          }
        }
      } catch (_) {}
    }

    try {
      final docDir = await getApplicationDocumentsDirectory();
      if (await docDir.exists() && !paths.contains(docDir.path)) {
        paths.add(docDir.path);
      }
    } catch (_) {}

    return paths;
  }

  /// Automatically scans standard device music locations after requesting permission.
  Future<IndexingResult> scanStandardDeviceDirectories() async {
    await requestStoragePermission();
    final dirs = await getStandardMusicDirectories();

    final allAudioFiles = <File>[];
    for (final dirPath in dirs) {
      final dir = Directory(dirPath);
      try {
        if (await dir.exists()) {
          await for (final entity in dir.list(recursive: true, followLinks: false)) {
            if (entity is File) {
              final ext = p.extension(entity.path).replaceAll('.', '').toLowerCase();
              if (_supportedExtensions.contains(ext)) {
                allAudioFiles.add(entity);
              }
            }
          }
        }
      } catch (_) {}
    }

    return indexAudioFiles(allAudioFiles);
  }

  /// Indexes a list of file paths (e.g. from FilePicker multi-select).
  Future<IndexingResult> scanPickedFiles(List<String> filePaths) async {
    final files = <File>[];
    for (final path in filePaths) {
      final file = File(path);
      if (file.existsSync()) {
        final ext = p.extension(path).replaceAll('.', '').toLowerCase();
        if (_supportedExtensions.contains(ext)) {
          files.add(file);
        }
      }
    }
    return indexAudioFiles(files);
  }

  /// Scans a directory or list of file paths and incrementally updates the local Drift database.
  Future<IndexingResult> scanDirectory(String directoryPath) async {
    final dir = Directory(directoryPath);
    if (!await dir.exists()) {
      return const IndexingResult(
        totalScanned: 0,
        newTracksAdded: 0,
        tracksUpdated: 0,
        unavailableMarked: 0,
      );
    }

    final audioFiles = <File>[];
    try {
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is File) {
          final ext = p.extension(entity.path).replaceAll('.', '').toLowerCase();
          if (_supportedExtensions.contains(ext)) {
            audioFiles.add(entity);
          }
        }
      }
    } catch (_) {}

    return indexAudioFiles(audioFiles);
  }

  /// Indexes a specified list of audio files incrementally inside a single SQLite transaction.
  Future<IndexingResult> indexAudioFiles(List<File> audioFiles) async {
    return repository.transaction(() async {
      final existingTracks = await repository.getAllTracks();
    final existingMap = <String, Track>{
      for (final t in existingTracks) t.uriPath: t,
    };

    final allArtists = await repository.getAllArtists();
    final artistMap = <String, Artist>{
      for (final a in allArtists) a.name.toLowerCase(): a,
    };

    int newTracksCount = 0;
    int updatedTracksCount = 0;
    final scannedUris = <String>{};

    for (final file in audioFiles) {
      final uriPath = file.path;
      scannedUris.add(uriPath);

      final stat = await file.stat();
      final currentSize = stat.size;
      final currentModified = stat.modified;

      final existingTrack = existingMap[uriPath];

      if (existingTrack == null) {
        // --- NEW FILE INSERTION ---
        final metadata = await metadataExtractor.extractMetadata(uriPath);

        // 1. Resolve Artist
        final artistName = metadata.artist ?? 'Unknown Artist';
        final artistKey = artistName.toLowerCase();
        int? artistId = artistMap[artistKey]?.id;

        if (artistId == null) {
          artistId = await repository.insertArtist(
            ArtistsCompanion(
              name: Value(artistName),
            ),
          );
          final newArtist = await repository.getArtistById(artistId);
          if (newArtist != null) {
            artistMap[artistKey] = newArtist;
          }
        }

        // 2. Resolve Album
        final albumTitle = metadata.album ?? 'Unknown Album';
        final albumsByArtist = await repository.getAlbumsByArtist(artistId);
        int? albumId;
        for (final alb in albumsByArtist) {
          if (alb.title.toLowerCase() == albumTitle.toLowerCase()) {
            albumId = alb.id;
            break;
          }
        }

        if (albumId == null) {
          albumId = await repository.insertAlbum(
            AlbumsCompanion(
              title: Value(albumTitle),
              releaseYear: Value(metadata.year),
              artistId: Value(artistId),
            ),
          );

          // Extract artwork for new album
          if (metadata.hasEmbeddedArtwork) {
            final artwork = await metadataExtractor.extractArtwork(uriPath);
            if (artwork != null) {
              final coverPath =
                  await artworkCacheManager.saveAlbumArtwork(albumId, artwork);
              if (coverPath != null) {
                // Update album with cover path
              }
            }
          }
        }

        // 3. Insert Track
        await repository.insertTrack(
          TracksCompanion(
            title: Value(metadata.title ?? p.basenameWithoutExtension(uriPath)),
            uriPath: Value(uriPath),
            trackNumber: Value(metadata.trackNumber),
            durationMs: Value(metadata.durationMs),
            format: Value(metadata.format),
            bitrate: Value(metadata.bitrate),
            fileSize: Value(currentSize),
            lastModified: Value(currentModified),
            isAvailable: const Value(true),
            artistId: Value(artistId),
            albumId: Value(albumId),
          ),
        );
        newTracksCount++;
      } else {
        // --- INCREMENTAL CHECK FOR EXISTING FILE ---
        final sizeChanged = existingTrack.fileSize != currentSize;
        final modifiedChanged =
            existingTrack.lastModified.millisecondsSinceEpoch !=
                currentModified.millisecondsSinceEpoch;

        if (sizeChanged || modifiedChanged || !existingTrack.isAvailable) {
          final metadata = await metadataExtractor.extractMetadata(uriPath);
          final updatedTrack = existingTrack.copyWith(
            title: metadata.title ?? p.basenameWithoutExtension(uriPath),
            trackNumber: Value(metadata.trackNumber),
            durationMs: Value(metadata.durationMs),
            format: Value(metadata.format),
            bitrate: Value(metadata.bitrate),
            fileSize: currentSize,
            lastModified: currentModified,
            isAvailable: true,
          );
          await repository.updateTrack(updatedTrack);
          updatedTracksCount++;
        }
      }
    }

    // --- MARK MISSING FILES AS UNAVAILABLE ---
    int unavailableCount = 0;
    for (final track in existingTracks) {
      if (!scannedUris.contains(track.uriPath) && track.isAvailable) {
        final unavailableTrack = track.copyWith(isAvailable: false);
        await repository.updateTrack(unavailableTrack);
        unavailableCount++;
      }
    }

    return IndexingResult(
      totalScanned: audioFiles.length,
      newTracksAdded: newTracksCount,
      tracksUpdated: updatedTracksCount,
      unavailableMarked: unavailableCount,
    );
    });
  }
}
