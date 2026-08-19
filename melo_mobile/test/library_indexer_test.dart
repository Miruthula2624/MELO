import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melo_mobile/data/datasources/artwork_cache_manager.dart';
import 'package:melo_mobile/data/datasources/local_metadata_extractor.dart';
import 'package:melo_mobile/data/local/app_database.dart';
import 'package:melo_mobile/data/repositories/local_music_repository.dart';
import 'package:melo_mobile/services/library_indexer_service.dart';

class MockMetadataExtractor implements LocalMetadataExtractor {
  final Map<String, AudioFileMetadata> _metadataMap = {};

  void setMockMetadata(String uriPath, AudioFileMetadata metadata) {
    _metadataMap[uriPath] = metadata;
  }

  @override
  Future<AudioFileMetadata> extractMetadata(String uriPath) async {
    return _metadataMap[uriPath] ??
        AudioFileMetadata(
          title: 'Mock Track',
          artist: 'Mock Artist',
          album: 'Mock Album',
          format: 'mp3',
        );
  }

  @override
  Future<ExtractedArtwork?> extractArtwork(String uriPath) async {
    return null;
  }
}

void main() {
  late MeloLocalDatabase db;
  late LocalMusicRepository repository;
  late MockMetadataExtractor metadataExtractor;
  late ArtworkCacheManager artworkCacheManager;
  late LibraryIndexerService indexerService;
  late Directory tempDir;

  setUp(() async {
    db = MeloLocalDatabase.forTesting(NativeDatabase.memory());
    repository = LocalMusicRepository(db);
    metadataExtractor = MockMetadataExtractor();
    tempDir = await Directory.systemTemp.createTemp('melo_indexer_test');
    artworkCacheManager = ArtworkCacheManager(tempDir.path);
    indexerService = LibraryIndexerService(
      repository: repository,
      metadataExtractor: metadataExtractor,
      artworkCacheManager: artworkCacheManager,
    );
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('First scan indexes new audio files and creates Artist, Album, & Track records', () async {
    final audioFile1 = File('${tempDir.path}/song1.mp3');
    await audioFile1.writeAsString('audio content 1');

    metadataExtractor.setMockMetadata(
      audioFile1.path,
      const AudioFileMetadata(
        title: 'Symphony No. 1',
        artist: 'Beethoven',
        album: 'Classics Vol 1',
        trackNumber: 1,
        durationMs: 300000,
        format: 'mp3',
      ),
    );

    final result = await indexerService.indexAudioFiles([audioFile1]);
    expect(result.totalScanned, equals(1));
    expect(result.newTracksAdded, equals(1));
    expect(result.tracksUpdated, equals(0));

    final tracks = await repository.getAllTracks();
    expect(tracks, hasLength(1));
    expect(tracks.first.title, equals('Symphony No. 1'));
    expect(tracks.first.uriPath, equals(audioFile1.path));
    expect(tracks.first.isAvailable, isTrue);

    final artists = await repository.getAllArtists();
    expect(artists, hasLength(1));
    expect(artists.first.name, equals('Beethoven'));

    final albums = await repository.getAlbumsByArtist(artists.first.id);
    expect(albums, hasLength(1));
    expect(albums.first.title, equals('Classics Vol 1'));
  });

  test('Incremental re-scan skips unmodified files and sets is_available to false for missing files', () async {
    final audioFile1 = File('${tempDir.path}/song1.mp3');
    final audioFile2 = File('${tempDir.path}/song2.mp3');
    await audioFile1.writeAsString('audio content 1');
    await audioFile2.writeAsString('audio content 2');

    metadataExtractor.setMockMetadata(
      audioFile1.path,
      const AudioFileMetadata(title: 'Song 1', artist: 'Artist A', album: 'Album A'),
    );
    metadataExtractor.setMockMetadata(
      audioFile2.path,
      const AudioFileMetadata(title: 'Song 2', artist: 'Artist A', album: 'Album A'),
    );

    // Initial scan
    await indexerService.indexAudioFiles([audioFile1, audioFile2]);
    final initialTracks = await repository.getAllTracks();
    expect(initialTracks, hasLength(2));
    expect(initialTracks.every((t) => t.isAvailable), isTrue);

    // Second scan with only audioFile1 (audioFile2 deleted / missing)
    final res2 = await indexerService.indexAudioFiles([audioFile1]);
    expect(res2.totalScanned, equals(1));
    expect(res2.newTracksAdded, equals(0));
    expect(res2.unavailableMarked, equals(1));

    final track1 = await repository.getTrackByUri(audioFile1.path);
    final track2 = await repository.getTrackByUri(audioFile2.path);

    expect(track1, isNotNull);
    expect(track1!.isAvailable, isTrue);

    expect(track2, isNotNull);
    expect(track2!.isAvailable, isFalse); // Marked unavailable, not deleted

    // Third scan restoring audioFile2 -> is_available set back to true
    final res3 = await indexerService.indexAudioFiles([audioFile1, audioFile2]);
    expect(res3.totalScanned, equals(2));

    final track2Restored = await repository.getTrackByUri(audioFile2.path);
    expect(track2Restored!.isAvailable, isTrue);
  });
}
