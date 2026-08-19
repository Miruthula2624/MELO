import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:melo_mobile/data/datasources/audio_metadata_extractor_impl.dart';
import 'package:melo_mobile/data/datasources/artwork_cache_manager.dart';
import 'package:melo_mobile/data/datasources/local_metadata_extractor.dart';

void main() {
  late AudioMetadataExtractorImpl extractor;
  late Directory tempDir;

  setUp(() async {
    extractor = AudioMetadataExtractorImpl();
    tempDir = await Directory.systemTemp.createTemp('melo_artwork_test');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('AudioMetadataExtractorImpl falls back to clean filename for non-existent file', () async {
    final metadata = await extractor.extractMetadata('/fake/path/My_Awesome_Track.mp3');
    expect(metadata.title, equals('My_Awesome_Track'));
    expect(metadata.artist, equals('Unknown Artist'));
    expect(metadata.album, equals('Unknown Album'));
    expect(metadata.format, equals('mp3'));
    expect(metadata.hasEmbeddedArtwork, isFalse);
  });

  test('ArtworkCacheManager saves and deletes artwork bytes on disk', () async {
    final cacheManager = ArtworkCacheManager(tempDir.path);
    final artwork = ExtractedArtwork(
      mimeType: 'image/jpeg',
      bytes: Uint8List.fromList([1, 2, 3, 4, 5]),
    );

    final savedPath = await cacheManager.saveAlbumArtwork(42, artwork);
    expect(savedPath, isNotNull);
    final savedFile = File(savedPath!);
    expect(await savedFile.exists(), isTrue);
    expect(await savedFile.readAsBytes(), equals([1, 2, 3, 4, 5]));

    await cacheManager.deleteAlbumArtwork(42);
    expect(await savedFile.exists(), isFalse);
  });
}
