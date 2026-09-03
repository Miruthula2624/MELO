import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melo_mobile/data/local/app_database.dart';
import 'package:melo_mobile/data/repositories/local_music_repository.dart';
import 'package:melo_mobile/presentation/state/player_state_notifier.dart';
import 'package:melo_mobile/services/audio_player_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MeloLocalDatabase db;
  late LocalMusicRepository repository;
  late AudioPlayerService playerService;
  late PlayerStateNotifier playerNotifier;

  setUp(() {
    db = MeloLocalDatabase.forTesting(NativeDatabase.memory());
    repository = LocalMusicRepository(db);
    playerService = AudioPlayerService();
    playerNotifier = PlayerStateNotifier(
      repository: repository,
      playerService: playerService,
    );
  });

  tearDown(() async {
    playerNotifier.dispose();
    await playerService.dispose();
    await db.close();
  });

  group('Milestone 11: Album, Artist & History Tests', () {
    test('1. Album track ordering: tracks returned deterministically by trackNumber ASC', () async {
      final now = DateTime.now();

      final albumId = await repository.insertAlbum(
        AlbumsCompanion(
          title: const drift.Value('Chronology'),
          releaseYear: const drift.Value(2024),
        ),
      );

      // Insert tracks in non-sequential order: 3, 1, 2
      await repository.insertTrack(
        TracksCompanion(
          title: const drift.Value('Third Movement'),
          albumId: drift.Value(albumId),
          trackNumber: const drift.Value(3),
          uriPath: const drift.Value('/music/track3.mp3'),
          fileSize: const drift.Value(1000),
          lastModified: drift.Value(now),
          isAvailable: const drift.Value(true),
        ),
      );

      await repository.insertTrack(
        TracksCompanion(
          title: const drift.Value('First Movement'),
          albumId: drift.Value(albumId),
          trackNumber: const drift.Value(1),
          uriPath: const drift.Value('/music/track1.mp3'),
          fileSize: const drift.Value(1000),
          lastModified: drift.Value(now),
          isAvailable: const drift.Value(true),
        ),
      );

      await repository.insertTrack(
        TracksCompanion(
          title: const drift.Value('Second Movement'),
          albumId: drift.Value(albumId),
          trackNumber: const drift.Value(2),
          uriPath: const drift.Value('/music/track2.mp3'),
          fileSize: const drift.Value(1000),
          lastModified: drift.Value(now),
          isAvailable: const drift.Value(true),
        ),
      );

      final albumTracks = await repository.getTracksByAlbum(albumId);
      expect(albumTracks.length, 3);
      expect(albumTracks[0].trackNumber, 1);
      expect(albumTracks[0].title, 'First Movement');
      expect(albumTracks[1].trackNumber, 2);
      expect(albumTracks[1].title, 'Second Movement');
      expect(albumTracks[2].trackNumber, 3);
      expect(albumTracks[2].title, 'Third Movement');

      // Test reactive stream also emits correctly ordered list
      final streamTracks = await repository.watchTracksByAlbum(albumId).first;
      expect(streamTracks.map((t) => t.trackNumber).toList(), [1, 2, 3]);
    });

    test('2. Artist discography and tracks association', () async {
      final now = DateTime.now();

      final artistId = await repository.insertArtist(
        const ArtistsCompanion(
          name: drift.Value('Aurora Borealis'),
          bio: drift.Value('Ambient electronic artist'),
        ),
      );

      final album1Id = await repository.insertAlbum(
        AlbumsCompanion(
          title: const drift.Value('Solar Flares'),
          artistId: drift.Value(artistId),
          releaseYear: const drift.Value(2023),
        ),
      );

      final album2Id = await repository.insertAlbum(
        AlbumsCompanion(
          title: const drift.Value('Northern Lights'),
          artistId: drift.Value(artistId),
          releaseYear: const drift.Value(2024),
        ),
      );

      await repository.insertTrack(
        TracksCompanion(
          title: const drift.Value('Flare 1'),
          artistId: drift.Value(artistId),
          albumId: drift.Value(album1Id),
          uriPath: const drift.Value('/music/flare1.mp3'),
          fileSize: const drift.Value(1000),
          lastModified: drift.Value(now),
          isAvailable: const drift.Value(true),
        ),
      );

      await repository.insertTrack(
        TracksCompanion(
          title: const drift.Value('Light 1'),
          artistId: drift.Value(artistId),
          albumId: drift.Value(album2Id),
          uriPath: const drift.Value('/music/light1.mp3'),
          fileSize: const drift.Value(1000),
          lastModified: drift.Value(now),
          isAvailable: const drift.Value(true),
        ),
      );

      final artistAlbums = await repository.getAlbumsByArtist(artistId);
      expect(artistAlbums.length, 2);
      expect(artistAlbums.map((a) => a.title).toSet(), {'Solar Flares', 'Northern Lights'});

      final artistTracks = await repository.getTracksByArtist(artistId);
      expect(artistTracks.length, 2);
      expect(artistTracks.map((t) => t.title).toSet(), {'Flare 1', 'Light 1'});
    });

    test('3. Album queue integration loads tracks into PlayerStateNotifier in order', () async {
      final now = DateTime.now();

      final albumId = await repository.insertAlbum(
        const AlbumsCompanion(title: drift.Value('Queue Test Album')),
      );

      final track1Id = await repository.insertTrack(
        TracksCompanion(
          title: const drift.Value('Intro'),
          albumId: drift.Value(albumId),
          trackNumber: const drift.Value(1),
          uriPath: const drift.Value('/music/intro.mp3'),
          fileSize: const drift.Value(1000),
          lastModified: drift.Value(now),
          isAvailable: const drift.Value(true),
        ),
      );

      final track2Id = await repository.insertTrack(
        TracksCompanion(
          title: const drift.Value('Outro'),
          albumId: drift.Value(albumId),
          trackNumber: const drift.Value(2),
          uriPath: const drift.Value('/music/outro.mp3'),
          fileSize: const drift.Value(1000),
          lastModified: drift.Value(now),
          isAvailable: const drift.Value(true),
        ),
      );

      final albumTracks = await repository.getTracksByAlbum(albumId);
      playerNotifier.setQueue(albumTracks, initialIndex: 0);

      expect(playerNotifier.queue.length, 2);
      expect(playerNotifier.queue[0].id, track1Id);
      expect(playerNotifier.queue[1].id, track2Id);
      expect(playerNotifier.currentTrack?.id, track1Id);
      expect(playerNotifier.currentIndex, 0);
    });

    test('4. History logging, chronological retrieval, and clearHistory', () async {
      final now = DateTime.now();

      final trackId = await repository.insertTrack(
        TracksCompanion(
          title: const drift.Value('Historical Song'),
          uriPath: const drift.Value('/music/history.mp3'),
          fileSize: const drift.Value(1000),
          lastModified: drift.Value(now),
          isAvailable: const drift.Value(true),
        ),
      );

      final t1 = now.subtract(const Duration(minutes: 30));
      final t2 = now.subtract(const Duration(minutes: 5));

      await repository.recordPlayHistory(
        PlayHistoryCompanion(
          trackId: drift.Value(trackId),
          playedAt: drift.Value(t1),
          completionPercentage: const drift.Value(0.85),
        ),
      );

      await repository.recordPlayHistory(
        PlayHistoryCompanion(
          trackId: drift.Value(trackId),
          playedAt: drift.Value(t2),
          completionPercentage: const drift.Value(1.0),
        ),
      );

      // Verify recent-history retrieval is ordered descending by playedAt
      final history = await repository.getRecentHistory();
      expect(history.length, 2);
      expect(history[0].playedAt.isAfter(history[1].playedAt), isTrue);
      expect(history[0].completionPercentage, 1.0);

      // Verify watchRecentHistoryWithTracks joins track correctly
      final joinedHistory = await repository.watchRecentHistoryWithTracks().first;
      expect(joinedHistory.length, 2);
      expect(joinedHistory[0].track.title, 'Historical Song');

      // Clear history
      final deletedCount = await repository.clearHistory();
      expect(deletedCount, 2);

      final historyAfterClear = await repository.getRecentHistory();
      expect(historyAfterClear.isEmpty, isTrue);
    });
  });
}
