import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'local_metadata_extractor.dart';

/// Service managing extracted cover artwork images on local disk storage.
class ArtworkCacheManager {
  final String? _overrideDir;

  ArtworkCacheManager([this._overrideDir]);

  Future<Directory> _getCoversDirectory() async {
    if (_overrideDir != null) {
      final dir = Directory(p.join(_overrideDir, 'covers'));
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir;
    }
    final appDir = await getApplicationDocumentsDirectory();
    final coversDir = Directory(p.join(appDir.path, 'covers'));
    if (!await coversDir.exists()) {
      await coversDir.create(recursive: true);
    }
    return coversDir;
  }

  /// Saves raw extracted artwork bytes to local cache directory as a JPEG file for an album.
  Future<String?> saveAlbumArtwork(int albumId, ExtractedArtwork artwork) async {
    try {
      final coversDir = await _getCoversDirectory();
      final filePath = p.join(coversDir.path, 'album_$albumId.jpg');
      final file = File(filePath);
      await file.writeAsBytes(artwork.bytes);
      return filePath;
    } catch (_) {
      return null;
    }
  }

  /// Deletes orphaned cover artwork file for a given album ID if present.
  Future<void> deleteAlbumArtwork(int albumId) async {
    try {
      final coversDir = await _getCoversDirectory();
      final filePath = p.join(coversDir.path, 'album_$albumId.jpg');
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }

  /// Calculates the total disk space in bytes consumed by the artwork cache.
  Future<int> getCacheSizeBytes() async {
    try {
      final coversDir = await _getCoversDirectory();
      if (!await coversDir.exists()) return 0;
      int totalBytes = 0;
      final files = coversDir.listSync(recursive: false);
      for (final file in files) {
        if (file is File) {
          totalBytes += await file.length();
        }
      }
      return totalBytes;
    } catch (_) {
      return 0;
    }
  }

  /// Deletes all cached album cover images from disk.
  Future<void> clearAllCache() async {
    try {
      final coversDir = await _getCoversDirectory();
      if (await coversDir.exists()) {
        final files = coversDir.listSync(recursive: false);
        for (final file in files) {
          if (file is File) {
            await file.delete();
          }
        }
      }
    } catch (_) {}
  }
}

