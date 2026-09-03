import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melo_mobile/data/local/app_database.dart';
import 'package:melo_mobile/data/repositories/local_music_repository.dart';
import 'package:melo_mobile/presentation/state/player_state_notifier.dart';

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
    int? artistId,
    int? albumId,
  }) async {
    final now = DateTime.now();
    final id = await repository.insertTrack(
      TracksCompanion(
        title: drift.Value(title),
        uriPath: drift.Value(uri),
        fileSize: const drift.Value(1024),
        lastModified: drift.Value(now),
        isAvailable: const drift.Value(true),
        artistId: artistId != null ? drift.Value(artistId) : const drift.Value.absent(),
        albumId: albumId != null ? drift.Value(albumId) : const drift.Value.absent(),
      ),
    );
    final track = await repository.getTrackById(id);
    return track!;
  }

  group('Playlist Operations', () {
    test('1. Playlist creation and 2. reading', () async {
      final now = DateTime.now();
      final id = await repository.createPlaylist(
        PlaylistsCompanion(
          name: const drift.Value('Road Trip Mix'),
          description: const drift.Value('Best driving songs'),
          createdAt: drift.Value(now),
          updatedAt: drift.Value(now),
        ),
      );

      final playlists = await repository.getAllPlaylists();
      expect(playlists.length, 1);
      expect(playlists.first.id, id);
      expect(playlists.first.name, 'Road Trip Mix');
      expect(playlists.first.description, 'Best driving songs');
    });

    test('3. Playlist rename and description update', () async {
      final now = DateTime.now();
      final id = await repository.createPlaylist(
        PlaylistsCompanion(
          name: const drift.Value('Old Name'),
          createdAt: drift.Value(now),
          updatedAt: drift.Value(now),
        ),
      );

      final success = await repository.renamePlaylist(
        id,
        'New Name',
        newDescription: 'Updated description',
      );
      expect(success, isTrue);

      final playlists = await repository.getAllPlaylists();
      expect(playlists.first.name, 'New Name');
      expect(playlists.first.description, 'Updated description');
    });

    test('4. Adding multiple tracks and 5. Playlist track ordering', () async {
      final now = DateTime.now();
      final playlistId = await repository.createPlaylist(
        PlaylistsCompanion(
          name: const drift.Value('Study Beats'),
          createdAt: drift.Value(now),
          updatedAt: drift.Value(now),
        ),
      );

      final trackA = await createSampleTrack(title: 'Track A', uri: '/music/a.mp3');
      final trackB = await createSampleTrack(title: 'Track B', uri: '/music/b.mp3');
      final trackC = await createSampleTrack(title: 'Track C', uri: '/music/c.mp3');

      await repository.addTrackToPlaylist(
        PlaylistTracksCompanion(
          playlistId: drift.Value(playlistId),
          trackId: drift.Value(trackA.id),
          position: const drift.Value(0),
        ),
      );
      await repository.addTrackToPlaylist(
        PlaylistTracksCompanion(
          playlistId: drift.Value(playlistId),
          trackId: drift.Value(trackB.id),
          position: const drift.Value(1),
        ),
      );
      await repository.addTrackToPlaylist(
        PlaylistTracksCompanion(
          playlistId: drift.Value(playlistId),
          trackId: drift.Value(trackC.id),
          position: const drift.Value(2),
        ),
      );

      final tracks = await repository.getPlaylistTracksList(playlistId);
      expect(tracks.length, 3);
      expect(tracks[0].title, 'Track A');
      expect(tracks[1].title, 'Track B');
      expect(tracks[2].title, 'Track C');

      // Test reordering track 0 to position 2
      await repository.reorderPlaylistTracks(playlistId, 0, 2);
      final reordered = await repository.getPlaylistTracksList(playlistId);
      expect(reordered[0].title, 'Track B');
      expect(reordered[1].title, 'Track C');
      expect(reordered[2].title, 'Track A');
    });

    test('6. Removing a track from playlist', () async {
      final now = DateTime.now();
      final playlistId = await repository.createPlaylist(
        PlaylistsCompanion(
          name: const drift.Value('Party Mix'),
          createdAt: drift.Value(now),
          updatedAt: drift.Value(now),
        ),
      );

      final track1 = await createSampleTrack(title: 'Dance 1', uri: '/music/d1.mp3');
      final track2 = await createSampleTrack(title: 'Dance 2', uri: '/music/d2.mp3');

      await repository.addTrackToPlaylist(
        PlaylistTracksCompanion(
          playlistId: drift.Value(playlistId),
          trackId: drift.Value(track1.id),
          position: const drift.Value(0),
        ),
      );
      await repository.addTrackToPlaylist(
        PlaylistTracksCompanion(
          playlistId: drift.Value(playlistId),
          trackId: drift.Value(track2.id),
          position: const drift.Value(1),
        ),
      );

      final removedCount = await repository.removeTrackFromPlaylist(playlistId, track1.id);
      expect(removedCount, 1);

      final remaining = await repository.getPlaylistTracksList(playlistId);
      expect(remaining.length, 1);
      expect(remaining.first.title, 'Dance 2');
    });

    test('7. Playlist deletion cascades', () async {
      final now = DateTime.now();
      final playlistId = await repository.createPlaylist(
        PlaylistsCompanion(
          name: const drift.Value('Temp Playlist'),
          createdAt: drift.Value(now),
          updatedAt: drift.Value(now),
        ),
      );

      final track = await createSampleTrack(title: 'Song', uri: '/music/song.mp3');
      await repository.addTrackToPlaylist(
        PlaylistTracksCompanion(
          playlistId: drift.Value(playlistId),
          trackId: drift.Value(track.id),
          position: const drift.Value(0),
        ),
      );

      await repository.deletePlaylist(playlistId);

      final playlists = await repository.getAllPlaylists();
      expect(playlists.isEmpty, isTrue);

      final playlistTracks = await repository.getPlaylistTracks(playlistId);
      expect(playlistTracks.isEmpty, isTrue);
    });
  });

  group('Favorites Operations', () {
    test('8. Add favorite, 9. Remove favorite, and check isFavorite', () async {
      final track = await createSampleTrack(title: 'Lovely Day', uri: '/music/lovely.mp3');

      expect(await repository.isFavorite(track.id), isFalse);

      await repository.addFavorite(
        FavoritesCompanion(
          trackId: drift.Value(track.id),
          createdAt: drift.Value(DateTime.now()),
        ),
      );

      expect(await repository.isFavorite(track.id), isTrue);

      await repository.removeFavorite(track.id);
      expect(await repository.isFavorite(track.id), isFalse);
    });

    test('10. Reactive favorites stream emits real-time updates', () async {
      final track1 = await createSampleTrack(title: 'Fav 1', uri: '/music/f1.mp3');
      final track2 = await createSampleTrack(title: 'Fav 2', uri: '/music/f2.mp3');

      final stream = repository.watchFavoriteTracks();
      final expectation = expectLater(
        stream,
        emitsInOrder([
          isEmpty,
          hasLength(1),
          hasLength(2),
          hasLength(1),
        ]),
      );

      await Future.delayed(const Duration(milliseconds: 50));

      await repository.addFavorite(
        FavoritesCompanion(
          trackId: drift.Value(track1.id),
          createdAt: drift.Value(DateTime.now()),
        ),
      );

      await Future.delayed(const Duration(milliseconds: 50));

      await repository.addFavorite(
        FavoritesCompanion(
          trackId: drift.Value(track2.id),
          createdAt: drift.Value(DateTime.now()),
        ),
      );

      await Future.delayed(const Duration(milliseconds: 50));

      await repository.removeFavorite(track1.id);

      await expectation;
    });
  });

  group('Offline Library Search', () {
    test('11. Search by track title, 12. artist, 13. album, 14. playlist', () async {
      final artistId = await repository.insertArtist(
        const ArtistsCompanion(name: drift.Value('Daft Punk')),
      );

      final albumId = await repository.insertAlbum(
        AlbumsCompanion(
          title: const drift.Value('Random Access Memories'),
          artistId: drift.Value(artistId),
        ),
      );

      await createSampleTrack(
        title: 'Get Lucky',
        uri: '/music/get_lucky.mp3',
        artistId: artistId,
        albumId: albumId,
      );

      final now = DateTime.now();
      await repository.createPlaylist(
        PlaylistsCompanion(
          name: const drift.Value('French Electronic'),
          createdAt: drift.Value(now),
          updatedAt: drift.Value(now),
        ),
      );

      // Track Search
      final trackResult = await repository.searchLibrary('lucky');
      expect(trackResult.tracks.length, 1);
      expect(trackResult.tracks.first.title, 'Get Lucky');

      // Artist Search
      final artistResult = await repository.searchLibrary('daft');
      expect(artistResult.artists.length, 1);
      expect(artistResult.artists.first.name, 'Daft Punk');

      // Album Search
      final albumResult = await repository.searchLibrary('memories');
      expect(albumResult.albums.length, 1);
      expect(albumResult.albums.first.title, 'Random Access Memories');

      // Playlist Search
      final playlistResult = await repository.searchLibrary('french');
      expect(playlistResult.playlists.length, 1);
      expect(playlistResult.playlists.first.name, 'French Electronic');

      // Empty Query
      final emptyResult = await repository.searchLibrary('');
      expect(emptyResult.isEmpty, isTrue);

      // No match Query
      final noMatchResult = await repository.searchLibrary('nonexistent_query_xyz');
      expect(noMatchResult.isEmpty, isTrue);
    });
  });

  group('15. Playlist -> PlayerStateNotifier Queue Integration', () {
    test('Loads playlist tracks into PlayerStateNotifier queue in order', () async {
      final notifier = PlayerStateNotifier(repository: repository);

      final track1 = await createSampleTrack(title: 'Intro', uri: '/music/1.mp3');
      final track2 = await createSampleTrack(title: 'Verse', uri: '/music/2.mp3');
      final track3 = await createSampleTrack(title: 'Chorus', uri: '/music/3.mp3');

      final playlistTracks = [track1, track2, track3];
      await notifier.setQueue(playlistTracks, initialIndex: 0);

      expect(notifier.queue.length, 3);
      expect(notifier.currentIndex, 0);
      expect(notifier.currentTrack?.title, 'Intro');

      // Reorder track 0 (Intro) to position 3 (after Chorus)
      notifier.reorderQueue(0, 3);
      expect(notifier.queue[0].title, 'Verse');
      expect(notifier.queue[1].title, 'Chorus');
      expect(notifier.queue[2].title, 'Intro');

      notifier.dispose();
    });
  });
}
