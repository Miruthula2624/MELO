import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:melo_mobile/data/local/app_database.dart';
import 'package:melo_mobile/data/repositories/local_music_repository.dart';

void main() {
  late MeloLocalDatabase db;
  late LocalMusicRepository repository;

  setUp(() {
    // Instantiate in-memory SQLite database for testing with foreign keys enabled
    db = MeloLocalDatabase.forTesting(NativeDatabase.memory());
    repository = LocalMusicRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('Database initializes cleanly and tables are created', () async {
    final artists = await repository.getAllArtists();
    expect(artists, isEmpty);

    final tracks = await repository.getAllTracks();
    expect(tracks, isEmpty);
  });

  test('Inserting and reading an Artist', () async {
    final artistId = await repository.insertArtist(
      const ArtistsCompanion(
        name: Value('Test Artist'),
        bio: Value('Test Biography'),
        imagePath: Value('/path/to/artist.jpg'),
      ),
    );

    expect(artistId, greaterThan(0));

    final artist = await repository.getArtistById(artistId);
    expect(artist, isNotNull);
    expect(artist!.name, equals('Test Artist'));
    expect(artist.bio, equals('Test Biography'));
    expect(artist.imagePath, equals('/path/to/artist.jpg'));
  });

  test('Inserting an Album linked to an Artist', () async {
    final artistId = await repository.insertArtist(
      const ArtistsCompanion(name: Value('Album Artist')),
    );

    final albumId = await repository.insertAlbum(
      AlbumsCompanion(
        title: const Value('Test Album'),
        releaseYear: const Value(2024),
        coverArtPath: const Value('/path/to/cover.jpg'),
        artistId: Value(artistId),
      ),
    );

    expect(albumId, greaterThan(0));

    final album = await repository.getAlbumById(albumId);
    expect(album, isNotNull);
    expect(album!.title, equals('Test Album'));
    expect(album.artistId, equals(artistId));

    final artistAlbums = await repository.getAlbumsByArtist(artistId);
    expect(artistAlbums, hasLength(1));
    expect(artistAlbums.first.id, equals(albumId));
  });

  test('Inserting a Track linked to Artist and Album', () async {
    final artistId = await repository.insertArtist(
      const ArtistsCompanion(name: Value('Track Artist')),
    );

    final albumId = await repository.insertAlbum(
      AlbumsCompanion(
        title: const Value('Track Album'),
        artistId: Value(artistId),
      ),
    );

    final now = DateTime.now();
    final trackId = await repository.insertTrack(
      TracksCompanion(
        title: const Value('Test Track Title'),
        uriPath: const Value('content://media/external/audio/media/1001'),
        trackNumber: const Value(1),
        durationMs: const Value(210000),
        format: const Value('flac'),
        bitrate: const Value(1411),
        fileSize: const Value(25000000),
        lastModified: Value(now),
        artistId: Value(artistId),
        albumId: Value(albumId),
      ),
    );

    expect(trackId, greaterThan(0));

    final track = await repository.getTrackById(trackId);
    expect(track, isNotNull);
    expect(track!.title, equals('Test Track Title'));
    expect(track.uriPath, equals('content://media/external/audio/media/1001'));
    expect(track.isAvailable, isTrue);
    expect(track.artistId, equals(artistId));
    expect(track.albumId, equals(albumId));

    final trackByUri = await repository.getTrackByUri('content://media/external/audio/media/1001');
    expect(trackByUri, isNotNull);
    expect(trackByUri!.id, equals(trackId));
  });

  test('Playlist creation and PlaylistTracks composite primary key relationship', () async {
    final playlistId = await repository.createPlaylist(
      const PlaylistsCompanion(
        name: Value('Roadtrip Mix'),
        description: Value('Best driving tracks'),
      ),
    );

    final trackId1 = await repository.insertTrack(
      TracksCompanion(
        title: const Value('Song 1'),
        uriPath: const Value('content://media/audio/1'),
        fileSize: const Value(1000),
        lastModified: Value(DateTime.now()),
      ),
    );

    final trackId2 = await repository.insertTrack(
      TracksCompanion(
        title: const Value('Song 2'),
        uriPath: const Value('content://media/audio/2'),
        fileSize: const Value(2000),
        lastModified: Value(DateTime.now()),
      ),
    );

    await repository.addTrackToPlaylist(
      PlaylistTracksCompanion(
        playlistId: Value(playlistId),
        trackId: Value(trackId1),
        position: const Value(1),
      ),
    );

    await repository.addTrackToPlaylist(
      PlaylistTracksCompanion(
        playlistId: Value(playlistId),
        trackId: Value(trackId2),
        position: const Value(2),
      ),
    );

    final playlistTracks = await repository.getPlaylistTracks(playlistId);
    expect(playlistTracks, hasLength(2));
    expect(playlistTracks[0].trackId, equals(trackId1));
    expect(playlistTracks[0].position, equals(1));
    expect(playlistTracks[1].trackId, equals(trackId2));
    expect(playlistTracks[1].position, equals(2));

    // Duplicate composite PK insertion (playlistId, trackId) should fail constraint
    expect(
      () => repository.addTrackToPlaylist(
        PlaylistTracksCompanion(
          playlistId: Value(playlistId),
          trackId: Value(trackId1),
          position: const Value(3),
        ),
      ),
      throwsA(isA<SqliteException>()),
    );
  });

  test('Favorites creation and unique track constraint behavior', () async {
    final trackId = await repository.insertTrack(
      TracksCompanion(
        title: const Value('Favorite Song'),
        uriPath: const Value('content://media/audio/fav1'),
        fileSize: const Value(3000),
        lastModified: Value(DateTime.now()),
      ),
    );

    final favId = await repository.addFavorite(
      FavoritesCompanion(
        trackId: Value(trackId),
      ),
    );
    expect(favId, greaterThan(0));

    final isFav = await repository.isFavorite(trackId);
    expect(isFav, isTrue);

    // Duplicate Favorite insertion for same trackId should throw unique constraint error
    expect(
      () => repository.addFavorite(
        FavoritesCompanion(
          trackId: Value(trackId),
        ),
      ),
      throwsA(isA<SqliteException>()),
    );

    final removeCount = await repository.removeFavorite(trackId);
    expect(removeCount, equals(1));
    expect(await repository.isFavorite(trackId), isFalse);
  });

  test('PlayHistory insertion and default values', () async {
    final trackId = await repository.insertTrack(
      TracksCompanion(
        title: const Value('Played Song'),
        uriPath: const Value('content://media/audio/play1'),
        fileSize: const Value(4000),
        lastModified: Value(DateTime.now()),
      ),
    );

    final playedAt = DateTime.now();
    final historyId = await repository.recordPlayHistory(
      PlayHistoryCompanion(
        trackId: Value(trackId),
        playedAt: Value(playedAt),
      ),
    );
    expect(historyId, greaterThan(0));

    final history = await repository.getRecentHistory(limit: 10);
    expect(history, hasLength(1));
    expect(history.first.trackId, equals(trackId));
    expect(history.first.completionPercentage, equals(1.0));
  });

  test('Foreign key constraint behavior: ON DELETE SET NULL on Artist deletion', () async {
    final artistId = await repository.insertArtist(
      const ArtistsCompanion(name: Value('Deletable Artist')),
    );

    final albumId = await repository.insertAlbum(
      AlbumsCompanion(
        title: const Value('Deletable Album'),
        artistId: Value(artistId),
      ),
    );

    final trackId = await repository.insertTrack(
      TracksCompanion(
        title: const Value('Deletable Track'),
        uriPath: const Value('content://media/audio/del1'),
        fileSize: const Value(5000),
        lastModified: Value(DateTime.now()),
        artistId: Value(artistId),
      ),
    );

    // Delete Artist
    await (db.delete(db.artists)..where((a) => a.id.equals(artistId))).go();

    // Verify Artist is deleted
    expect(await repository.getArtistById(artistId), isNull);

    // Verify Album & Track artistId set to NULL via ON DELETE SET NULL
    final album = await repository.getAlbumById(albumId);
    expect(album, isNotNull);
    expect(album!.artistId, isNull);

    final track = await repository.getTrackById(trackId);
    expect(track, isNotNull);
    expect(track!.artistId, isNull);
  });

  test('Uniqueness constraint behavior: Duplicate uriPath on Tracks throws exception', () async {
    await repository.insertTrack(
      TracksCompanion(
        title: const Value('Unique Song 1'),
        uriPath: const Value('content://media/audio/unique_path'),
        fileSize: const Value(1000),
        lastModified: Value(DateTime.now()),
      ),
    );

    expect(
      () => repository.insertTrack(
        TracksCompanion(
          title: const Value('Unique Song 2'),
          uriPath: const Value('content://media/audio/unique_path'),
          fileSize: const Value(2000),
          lastModified: Value(DateTime.now()),
        ),
      ),
      throwsA(isA<SqliteException>()),
    );
  });
}
