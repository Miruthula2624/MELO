import 'dart:io';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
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
    await for (final entity in dir.list(recursive: true, followLinks: false)) {
      if (entity is File) {
        final ext = p.extension(entity.path).replaceAll('.', '').toLowerCase();
        if (_supportedExtensions.contains(ext)) {
          audioFiles.add(entity);
        }
      }
    }

    return indexAudioFiles(audioFiles);
  }

  /// Indexes a specified list of audio files incrementally.
  Future<IndexingResult> indexAudioFiles(List<File> audioFiles) async {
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
  }
}
