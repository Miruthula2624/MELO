import 'dart:convert';
import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:melo_mobile/data/datasources/remote_api_client.dart';
import 'package:melo_mobile/data/local/app_database.dart';
import 'package:melo_mobile/data/repositories/local_music_repository.dart';
import 'package:melo_mobile/services/sync_service.dart';

void main() {
  late MeloLocalDatabase db;
  late LocalMusicRepository repository;

  setUp(() {
    db = MeloLocalDatabase.forTesting(NativeDatabase.memory());
    repository = LocalMusicRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<Track> createSampleTrack({
    required String title,
    required String uri,
  }) async {
    final now = DateTime.now();
    final id = await repository.insertTrack(
      TracksCompanion(
        title: drift.Value(title),
        uriPath: drift.Value(uri),
        fileSize: const drift.Value(1024),
        lastModified: drift.Value(now),
        isAvailable: const drift.Value(true),
      ),
    );
    final track = await repository.getTrackById(id);
    return track!;
  }

  group('SyncService Unit & Integration Tests', () {
    test('1. Sync payload serialization and 4. successful sync', () async {
      final now = DateTime.now();
      final track = await createSampleTrack(title: 'Sync Song', uri: 'content://music/sync1');

      final playlistId = await repository.createPlaylist(
        PlaylistsCompanion(
          name: const drift.Value('Cloud Backup Mix'),
          description: const drift.Value('Backup mix description'),
          createdAt: drift.Value(now),
          updatedAt: drift.Value(now),
        ),
      );

      await repository.addTrackToPlaylist(
        PlaylistTracksCompanion(
          playlistId: drift.Value(playlistId),
          trackId: drift.Value(track.id),
          position: const drift.Value(0),
        ),
      );

      await repository.addFavorite(
        FavoritesCompanion(
          trackId: drift.Value(track.id),
          createdAt: drift.Value(now),
        ),
      );

      await repository.recordPlayHistory(
        PlayHistoryCompanion(
          trackId: drift.Value(track.id),
          playedAt: drift.Value(now),
          completionPercentage: const drift.Value(1.0),
        ),
      );

      Map<String, dynamic>? receivedPushBody;

      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/sync/push') {
          receivedPushBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'playlists_synced': 1,
              'favorites_synced': 1,
              'play_history_synced': 1,
              'timestamp': DateTime.now().toUtc().toIso8601String(),
            }),
            200,
          );
        } else if (request.url.path == '/api/v1/sync/pull') {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'playlists': [
                {
                  'name': 'Cloud Backup Mix',
                  'description': 'Backup mix description',
                  'tracks': [],
                },
                {
                  'name': 'Remote Mix',
                  'description': 'Pulled from desktop',
                  'tracks': [],
                }
              ],
              'favorites': [],
              'total_tracks_synced': 1,
              'timestamp': DateTime.now().toUtc().toIso8601String(),
            }),
            200,
          );
        }
        return http.Response('Not Found', 404);
      });

      final apiClient = RemoteApiClient(httpClient: mockClient);
      final syncService = SyncService(
        repository: repository,
        apiClient: apiClient,
        initialServerUrl: 'http://localhost:8000',
      );

      expect(syncService.status, SyncStatus.idle);

      final success = await syncService.syncNow();
      expect(success, isTrue);
      expect(syncService.status, SyncStatus.success);
      expect(syncService.lastSyncedAt, isNotNull);
      expect(syncService.lastError, isNull);

      // Verify payload serialization
      expect(receivedPushBody, isNotNull);
      final playlists = receivedPushBody!['playlists'] as List<dynamic>;
      expect(playlists.length, 1);
      expect(playlists.first['name'], 'Cloud Backup Mix');
      expect(playlists.first['tracks'][0]['track_uri'], 'content://music/sync1');

      final favorites = receivedPushBody!['favorites'] as List<dynamic>;
      expect(favorites.length, 1);
      expect(favorites.first['track_uri'], 'content://music/sync1');

      // Verify remote playlist was pulled and merged
      final allPlaylists = await repository.getAllPlaylists();
      expect(allPlaylists.length, 2);
      expect(allPlaylists.any((p) => p.name == 'Remote Mix'), isTrue);

      syncService.dispose();
    });

    test('5. Backend HTTP error handling', () async {
      final mockClient = MockClient((request) async {
        return http.Response(jsonEncode({'detail': 'Internal server error'}), 500);
      });

      final apiClient = RemoteApiClient(httpClient: mockClient);
      final syncService = SyncService(
        repository: repository,
        apiClient: apiClient,
        initialServerUrl: 'http://localhost:8000',
      );

      final success = await syncService.syncNow();
      expect(success, isFalse);
      expect(syncService.status, SyncStatus.error);
      expect(syncService.lastError, contains('500'));

      syncService.dispose();
    });

    test('7. Backend unavailable handling and checkConnection', () async {
      final mockClient = MockClient((request) async {
        throw http.ClientException('Connection refused');
      });

      final apiClient = RemoteApiClient(httpClient: mockClient);
      final syncService = SyncService(
        repository: repository,
        apiClient: apiClient,
        initialServerUrl: 'http://192.168.1.99:8000',
      );

      final isOnline = await syncService.checkConnection();
      expect(isOnline, isFalse);
      expect(syncService.status, SyncStatus.offline);

      syncService.dispose();
    });

    test('8. Sync failure does not throw unhandled exception and preserves local data', () async {
      final mockClient = MockClient((request) async {
        throw Exception('Simulated network drop');
      });

      final apiClient = RemoteApiClient(httpClient: mockClient);
      final syncService = SyncService(
        repository: repository,
        apiClient: apiClient,
      );

      // Track created before sync failure
      await createSampleTrack(title: 'Local Only Song', uri: '/music/local.mp3');

      expect(() async => await syncService.syncNow(), returnsNormally);
      final result = await syncService.syncNow();
      expect(result, isFalse);
      expect(syncService.status, SyncStatus.error);

      // Local database remains 100% intact
      final tracks = await repository.getAllTracks();
      expect(tracks.length, 1);
      expect(tracks.first.title, 'Local Only Song');

      syncService.dispose();
    });
  });
}
