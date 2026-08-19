import 'dart:io';
import 'package:metadata_god/metadata_god.dart';
import 'package:path/path.dart' as p;
import 'local_metadata_extractor.dart';

/// Concrete implementation of LocalMetadataExtractor using metadata_god with fallback rules.
class AudioMetadataExtractorImpl implements LocalMetadataExtractor {
  static bool _isInitialized = false;

  AudioMetadataExtractorImpl() {
    if (!_isInitialized) {
      MetadataGod.initialize().then((_) {
        _isInitialized = true;
      }).catchError((_) {});
    }
  }

  @override
  Future<AudioFileMetadata> extractMetadata(String uriPath) async {
    final file = File(uriPath);
    final fileName = p.basenameWithoutExtension(uriPath);
    final extension = p.extension(uriPath).replaceAll('.', '').toLowerCase();

    if (!await file.exists()) {
      return AudioFileMetadata(
        title: fileName,
        artist: 'Unknown Artist',
        album: 'Unknown Album',
        format: extension.isNotEmpty ? extension : 'audio',
      );
    }

    try {
      if (!_isInitialized) {
        try {
          await MetadataGod.initialize();
          _isInitialized = true;
        } catch (_) {}
      }
      final metadata = await MetadataGod.readMetadata(file: uriPath);
      final rawTitle = metadata.title?.trim();
      final title = (rawTitle != null && rawTitle.isNotEmpty) ? rawTitle : fileName;

      final rawArtist = metadata.artist?.trim();
      final artist = (rawArtist != null && rawArtist.isNotEmpty) ? rawArtist : 'Unknown Artist';

      final rawAlbum = metadata.album?.trim();
      final album = (rawAlbum != null && rawAlbum.isNotEmpty) ? rawAlbum : 'Unknown Album';

      final durationMs = metadata.durationMs?.toInt();

      return AudioFileMetadata(
        title: title,
        artist: artist,
        album: album,
        trackNumber: metadata.trackNumber,
        discNumber: metadata.discNumber,
        durationMs: durationMs,
        year: metadata.year,
        genre: metadata.genre,
        format: extension,
        hasEmbeddedArtwork: metadata.picture != null,
      );
    } catch (_) {
      // Fallback for malformed files, unreadable tags, or headless unit test environment
      return AudioFileMetadata(
        title: fileName,
        artist: 'Unknown Artist',
        album: 'Unknown Album',
        format: extension,
        hasEmbeddedArtwork: false,
      );
    }
  }

  @override
  Future<ExtractedArtwork?> extractArtwork(String uriPath) async {
    final file = File(uriPath);
    if (!await file.exists()) return null;

    try {
      final metadata = await MetadataGod.readMetadata(file: uriPath);
      if (metadata.picture != null) {
        return ExtractedArtwork(
          mimeType: metadata.picture!.mimeType,
          bytes: metadata.picture!.data,
        );
      }
    } catch (_) {
      return null;
    }
    return null;
  }
}
