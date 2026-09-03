import 'package:drift/drift.dart' as drift;
import 'package:flutter/foundation.dart';
import '../data/datasources/remote_api_client.dart';
import '../data/local/app_database.dart';
import '../data/repositories/local_music_repository.dart';

enum SyncStatus { idle, syncing, success, error, offline }

/// Orchestrates optional cross-device synchronization and cloud backup with Python FastAPI backend.
class SyncService extends ChangeNotifier {
  final LocalMusicRepository repository;
  final RemoteApiClient apiClient;

  String _serverUrl = 'http://10.0.2.2:8000';
  SyncStatus _status = SyncStatus.idle;
  String? _lastError;
  DateTime? _lastSyncedAt;

  SyncService({
    required this.repository,
    RemoteApiClient? apiClient,
    String? initialServerUrl,
  }) : apiClient = apiClient ?? RemoteApiClient() {
    if (initialServerUrl != null && initialServerUrl.trim().isNotEmpty) {
      _serverUrl = initialServerUrl.trim();
    }
  }

  // --- GETTERS ---
  String get serverUrl => _serverUrl;
  SyncStatus get status => _status;
  String? get lastError => _lastError;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  bool get isSyncing => _status == SyncStatus.syncing;

  void setServerUrl(String url) {
    final clean = url.trim();
    if (clean.isNotEmpty && clean != _serverUrl) {
      _serverUrl = clean;
      _status = SyncStatus.idle;
      _lastError = null;
      notifyListeners();
    }
  }

  /// Pings the backend to check connectivity.
  Future<bool> checkConnection() async {
    try {
      final statusData = await apiClient.getSyncStatus(_serverUrl);
      final isReady = statusData['status'] == 'ready';
      if (isReady && _status != SyncStatus.syncing) {
        _status = SyncStatus.idle;
        _lastError = null;
        notifyListeners();
      }
      return isReady;
    } catch (e) {
      if (_status != SyncStatus.syncing) {
        _status = SyncStatus.offline;
        _lastError = e.toString();
        notifyListeners();
      }
      return false;
    }
  }

  Future<bool>? _activeSyncFuture;

  /// Performs a full push synchronization of local playlists, favorites, and history.
  Future<bool> syncNow() async {
    if (_activeSyncFuture != null) {
      return _activeSyncFuture!;
    }
    _activeSyncFuture = _performSync();
    try {
      return await _activeSyncFuture!;
    } finally {
      _activeSyncFuture = null;
    }
  }

  Future<bool> _performSync() async {
    _status = SyncStatus.syncing;
    _lastError = null;
    notifyListeners();

    try {
      // 1. Gather Playlists
      final localPlaylists = await repository.getAllPlaylists();
      final playlistPayloads = <Map<String, dynamic>>[];

      for (final p in localPlaylists) {
        final tracks = await repository.getPlaylistTracksList(p.id);
        final trackPayloads = <Map<String, dynamic>>[];

        for (int i = 0; i < tracks.length; i++) {
          final t = tracks[i];
          trackPayloads.add({
            'track_uri': t.uriPath,
            'position': i,
            'title': t.title,
          });
        }

        playlistPayloads.add({
          'name': p.name,
          'description': p.description,
          'tracks': trackPayloads,
          'created_at': p.createdAt.toUtc().toIso8601String(),
          'updated_at': p.updatedAt.toUtc().toIso8601String(),
        });
      }

      // 2. Gather Favorites
      final localFavorites = await repository.getFavoriteTracksList();
      final favoritePayloads = localFavorites
          .map((t) => {
                'track_uri': t.uriPath,
                'track_title': t.title,
              })
          .toList();

      // 3. Gather Recent Play History
      final localHistory = await repository.getRecentHistory(limit: 50);
      final historyPayloads = <Map<String, dynamic>>[];

      for (final h in localHistory) {
        final track = await repository.getTrackById(h.trackId);
        if (track != null) {
          historyPayloads.add({
            'track_uri': track.uriPath,
            'track_title': track.title,
            'played_at': h.playedAt.toUtc().toIso8601String(),
            'completion_percentage': h.completionPercentage,
          });
        }
      }

      // 4. Build Complete Payload
      final pushPayload = {
        'playlists': playlistPayloads,
        'favorites': favoritePayloads,
        'play_history': historyPayloads,
        'timestamp': DateTime.now().toUtc().toIso8601String(),
      };

      // 5. Send to Server
      await apiClient.pushSync(_serverUrl, pushPayload);

      // 6. Pull Remote Playlists & Merge
      final pullResult = await apiClient.pullSync(_serverUrl);
      if (pullResult['playlists'] is List) {
        final remotePlaylists = pullResult['playlists'] as List<dynamic>;
        for (final item in remotePlaylists) {
          if (item is Map<String, dynamic>) {
            final name = item['name'] as String?;
            if (name != null && name.isNotEmpty) {
              final exists = localPlaylists.any((lp) => lp.name.toLowerCase() == name.toLowerCase());
              if (!exists) {
                final now = DateTime.now();
                await repository.createPlaylist(
                  PlaylistsCompanion(
                    name: drift.Value(name),
                    description: item['description'] != null
                        ? drift.Value(item['description'] as String)
                        : const drift.Value.absent(),
                    createdAt: drift.Value(now),
                    updatedAt: drift.Value(now),
                  ),
                );
              }
            }
          }
        }
      }

      _status = SyncStatus.success;
      _lastSyncedAt = DateTime.now();
      _lastError = null;
      notifyListeners();
      return true;
    } catch (e) {
      _status = SyncStatus.error;
      _lastError = e is RemoteApiException ? e.message : e.toString();
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    apiClient.close();
    super.dispose();
  }
}
