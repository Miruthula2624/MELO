import 'dart:typed_data';

/// Value object representing extracted audio file metadata.
class AudioFileMetadata {
  final String? title;
  final String? artist;
  final String? album;
  final int? trackNumber;
  final int? discNumber;
  final int? durationMs;
  final int? year;
  final String? genre;
  final int? bitrate;
  final String? format;
  final bool hasEmbeddedArtwork;

  const AudioFileMetadata({
    this.title,
    this.artist,
    this.album,
    this.trackNumber,
    this.discNumber,
    this.durationMs,
    this.year,
    this.genre,
    this.bitrate,
    this.format,
    this.hasEmbeddedArtwork = false,
  });
}

/// Value object representing extracted cover artwork byte data.
class ExtractedArtwork {
  final String mimeType;
  final Uint8List bytes;

  const ExtractedArtwork({
    required this.mimeType,
    required this.bytes,
  });
}

/// Abstract interface for local audio metadata extraction to ensure vendor independence.
abstract class LocalMetadataExtractor {
  /// Extracts structured metadata tags from a given file URI / path.
  Future<AudioFileMetadata> extractMetadata(String uriPath);

  /// Extracts raw embedded artwork image bytes from a given file URI / path if available.
  Future<ExtractedArtwork?> extractArtwork(String uriPath);
}
