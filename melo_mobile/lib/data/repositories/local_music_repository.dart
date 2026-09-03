import 'package:drift/drift.dart';
import '../local/app_database.dart';

/// Aggregated search result container across all library entities.
class SearchResult {
  final List<Track> tracks;
  final List<Artist> artists;
  final List<Album> albums;
  final List<Playlist> playlists;

  const SearchResult({
    this.tracks = const [],
    this.artists = const [],
    this.albums = const [],
    this.playlists = const [],
  });

  bool get isEmpty => tracks.isEmpty && artists.isEmpty && albums.isEmpty && playlists.isEmpty;
}

/// Data access repository for MELO local SQLite database.
class LocalMusicRepository {
  final MeloLocalDatabase _db;

  LocalMusicRepository(this._db);

  /// Executes database operations inside a single SQLite transaction.
  Future<T> transaction<T>(Future<T> Function() action) => _db.transaction(action);

  // --- Artist CRUD Operations ---
  Future<int> insertArtist(ArtistsCompanion artist) => _db.into(_db.artists).insert(artist);

  Future<Artist?> getArtistById(int id) =>
      (_db.select(_db.artists)..where((a) => a.id.equals(id))).getSingleOrNull();

  Future<List<Artist>> getAllArtists() => _db.select(_db.artists).get();

  Stream<List<Artist>> watchAllArtists() => _db.select(_db.artists).watch();

  // --- Album CRUD Operations ---
  Future<int> insertAlbum(AlbumsCompanion album) => _db.into(_db.albums).insert(album);

  Future<Album?> getAlbumById(int id) =>
      (_db.select(_db.albums)..where((a) => a.id.equals(id))).getSingleOrNull();

  Future<List<Album>> getAlbumsByArtist(int artistId) =>
      (_db.select(_db.albums)..where((a) => a.artistId.equals(artistId))).get();

  Future<List<Album>> getAllAlbums() => _db.select(_db.albums).get();

  Stream<List<Album>> watchAllAlbums() => _db.select(_db.albums).watch();

  // --- Track CRUD Operations ---
  Future<int> insertTrack(TracksCompanion track) => _db.into(_db.tracks).insert(track);

  Future<bool> updateTrack(Track track) => _db.update(_db.tracks).replace(track);

  Future<Track?> getTrackById(int id) =>
      (_db.select(_db.tracks)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<Track?> getTrackByUri(String uriPath) =>
      (_db.select(_db.tracks)..where((t) => t.uriPath.equals(uriPath))).getSingleOrNull();

  Future<List<Track>> getAllTracks() => _db.select(_db.tracks).get();

  Stream<List<Track>> watchAllTracks() => _db.select(_db.tracks).watch();

  // --- Playlist CRUD Operations ---
  Future<int> createPlaylist(PlaylistsCompanion playlist) =>
      _db.into(_db.playlists).insert(playlist);

  Future<bool> renamePlaylist(int playlistId, String newName, {String? newDescription}) async {
    final companion = PlaylistsCompanion(
      name: Value(newName),
      updatedAt: Value(DateTime.now()),
      description: newDescription != null ? Value(newDescription) : const Value.absent(),
    );
    final count = await (_db.update(_db.playlists)..where((p) => p.id.equals(playlistId))).write(companion);
    return count > 0;
  }

  Future<int> deletePlaylist(int playlistId) =>
      (_db.delete(_db.playlists)..where((p) => p.id.equals(playlistId))).go();

  Future<List<Playlist>> getAllPlaylists() => _db.select(_db.playlists).get();

  Stream<List<Playlist>> watchAllPlaylists() =>
      (_db.select(_db.playlists)..orderBy([(p) => OrderingTerm.asc(p.name)])).watch();

  Future<void> addTrackToPlaylist(PlaylistTracksCompanion entry) =>
      _db.into(_db.playlistTracks).insert(entry);

  Future<int> removeTrackFromPlaylist(int playlistId, int trackId) async {
    return (_db.delete(_db.playlistTracks)
          ..where((pt) => pt.playlistId.equals(playlistId) & pt.trackId.equals(trackId)))
        .go();
  }

  Future<List<PlaylistTrack>> getPlaylistTracks(int playlistId) =>
      (_db.select(_db.playlistTracks)
            ..where((pt) => pt.playlistId.equals(playlistId))
            ..orderBy([(pt) => OrderingTerm.asc(pt.position)]))
          .get();

  Stream<List<Track>> watchPlaylistTracks(int playlistId) {
    final query = _db.select(_db.playlistTracks).join([
      innerJoin(_db.tracks, _db.tracks.id.equalsExp(_db.playlistTracks.trackId)),
    ])
      ..where(_db.playlistTracks.playlistId.equals(playlistId))
      ..orderBy([OrderingTerm.asc(_db.playlistTracks.position)]);

    return query.watch().map((rows) => rows.map((r) => r.readTable(_db.tracks)).toList());
  }

  Future<List<Track>> getPlaylistTracksList(int playlistId) async {
    final query = _db.select(_db.playlistTracks).join([
      innerJoin(_db.tracks, _db.tracks.id.equalsExp(_db.playlistTracks.trackId)),
    ])
      ..where(_db.playlistTracks.playlistId.equals(playlistId))
      ..orderBy([OrderingTerm.asc(_db.playlistTracks.position)]);

    final rows = await query.get();
    return rows.map((r) => r.readTable(_db.tracks)).toList();
  }

  Future<void> reorderPlaylistTracks(int playlistId, int oldIndex, int newIndex) async {
    return transaction(() async {
      final tracks = await getPlaylistTracks(playlistId);
      if (oldIndex < 0 || oldIndex >= tracks.length || newIndex < 0 || newIndex >= tracks.length) {
        return;
      }
      final item = tracks.removeAt(oldIndex);
      tracks.insert(newIndex, item);
      for (int i = 0; i < tracks.length; i++) {
        final t = tracks[i];
        await (_db.update(_db.playlistTracks)
              ..where((pt) => pt.playlistId.equals(playlistId) & pt.trackId.equals(t.trackId)))
            .write(PlaylistTracksCompanion(position: Value(i)));
      }
    });
  }

  // --- Favorites CRUD Operations ---
  Future<int> addFavorite(FavoritesCompanion favorite) =>
      _db.into(_db.favorites).insert(favorite);

  Future<int> removeFavorite(int trackId) =>
      (_db.delete(_db.favorites)..where((f) => f.trackId.equals(trackId))).go();

  Future<bool> isFavorite(int trackId) async {
    final entry = await (_db.select(_db.favorites)
          ..where((f) => f.trackId.equals(trackId)))
        .getSingleOrNull();
    return entry != null;
  }

  Stream<bool> watchIsFavorite(int trackId) {
    final query = _db.select(_db.favorites)..where((f) => f.trackId.equals(trackId));
    return query.watch().map((rows) => rows.isNotEmpty);
  }

  Stream<List<Track>> watchFavoriteTracks() {
    final query = _db.select(_db.favorites).join([
      innerJoin(_db.tracks, _db.tracks.id.equalsExp(_db.favorites.trackId)),
    ])
      ..orderBy([OrderingTerm.desc(_db.favorites.createdAt)]);

    return query.watch().map((rows) => rows.map((r) => r.readTable(_db.tracks)).toList());
  }

  Future<List<Track>> getFavoriteTracksList() async {
    final query = _db.select(_db.favorites).join([
      innerJoin(_db.tracks, _db.tracks.id.equalsExp(_db.favorites.trackId)),
    ])
      ..orderBy([OrderingTerm.desc(_db.favorites.createdAt)]);

    final rows = await query.get();
    return rows.map((r) => r.readTable(_db.tracks)).toList();
  }

  // --- PlayHistory CRUD Operations ---
  Future<int> recordPlayHistory(PlayHistoryCompanion entry) =>
      _db.into(_db.playHistory).insert(entry);

  Future<List<PlayHistoryEntry>> getRecentHistory({int limit = 50}) =>
      (_db.select(_db.playHistory)
            ..orderBy([(ph) => OrderingTerm.desc(ph.playedAt)])
            ..limit(limit))
          .get();

  Stream<List<PlayHistoryEntry>> watchRecentHistory({int limit = 50}) =>
      (_db.select(_db.playHistory)
            ..orderBy([(ph) => OrderingTerm.desc(ph.playedAt)])
            ..limit(limit))
          .watch();

  Stream<List<HistoryItemWithTrack>> watchRecentHistoryWithTracks({int limit = 50}) {
    final query = _db.select(_db.playHistory).join([
      innerJoin(_db.tracks, _db.tracks.id.equalsExp(_db.playHistory.trackId)),
    ])
      ..orderBy([OrderingTerm.desc(_db.playHistory.playedAt)])
      ..limit(limit);

    return query.watch().map((rows) => rows
        .map((r) => HistoryItemWithTrack(
              history: r.readTable(_db.playHistory),
              track: r.readTable(_db.tracks),
            ))
        .toList());
  }

  Future<int> clearHistory() => _db.delete(_db.playHistory).go();

  // --- Album & Artist Specific Track Queries ---
  Stream<List<Track>> watchTracksByAlbum(int albumId) =>
      (_db.select(_db.tracks)
            ..where((t) => t.albumId.equals(albumId))
            ..orderBy([(t) => OrderingTerm.asc(t.trackNumber), (t) => OrderingTerm.asc(t.title)]))
          .watch();

  Future<List<Track>> getTracksByAlbum(int albumId) =>
      (_db.select(_db.tracks)
            ..where((t) => t.albumId.equals(albumId))
            ..orderBy([(t) => OrderingTerm.asc(t.trackNumber), (t) => OrderingTerm.asc(t.title)]))
          .get();

  Stream<List<Track>> watchTracksByArtist(int artistId) =>
      (_db.select(_db.tracks)
            ..where((t) => t.artistId.equals(artistId))
            ..orderBy([(t) => OrderingTerm.asc(t.title)]))
          .watch();

  Future<List<Track>> getTracksByArtist(int artistId) =>
      (_db.select(_db.tracks)
            ..where((t) => t.artistId.equals(artistId))
            ..orderBy([(t) => OrderingTerm.asc(t.title)]))
          .get();

  // --- Offline Library Search ---
  Future<SearchResult> searchLibrary(String query) async {
    final cleanQuery = query.trim().toLowerCase();
    if (cleanQuery.isEmpty) return const SearchResult();

    final tracks = await (_db.select(_db.tracks)
          ..where((t) => t.title.lower().contains(cleanQuery)))
        .get();

    final artists = await (_db.select(_db.artists)
          ..where((a) => a.name.lower().contains(cleanQuery)))
        .get();

    final albums = await (_db.select(_db.albums)
          ..where((a) => a.title.lower().contains(cleanQuery)))
        .get();

    final playlists = await (_db.select(_db.playlists)
          ..where((p) => p.name.lower().contains(cleanQuery)))
        .get();

    return SearchResult(
      tracks: tracks,
      artists: artists,
      albums: albums,
      playlists: playlists,
    );
  }
}

/// Helper container combining a playback history event with its resolved track details.
class HistoryItemWithTrack {
  final PlayHistoryEntry history;
  final Track track;

  const HistoryItemWithTrack({
    required this.history,
    required this.track,
  });
}

