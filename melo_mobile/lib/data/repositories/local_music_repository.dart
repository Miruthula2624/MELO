import 'package:drift/drift.dart';
import '../local/app_database.dart';

/// Data access repository for MELO local SQLite database.
class LocalMusicRepository {
  final MeloLocalDatabase _db;

  LocalMusicRepository(this._db);

  // --- Artist CRUD Operations ---
  Future<int> insertArtist(ArtistsCompanion artist) => _db.into(_db.artists).insert(artist);

  Future<Artist?> getArtistById(int id) =>
      (_db.select(_db.artists)..where((a) => a.id.equals(id))).getSingleOrNull();

  Future<List<Artist>> getAllArtists() => _db.select(_db.artists).get();

  // --- Album CRUD Operations ---
  Future<int> insertAlbum(AlbumsCompanion album) => _db.into(_db.albums).insert(album);

  Future<Album?> getAlbumById(int id) =>
      (_db.select(_db.albums)..where((a) => a.id.equals(id))).getSingleOrNull();

  Future<List<Album>> getAlbumsByArtist(int artistId) =>
      (_db.select(_db.albums)..where((a) => a.artistId.equals(artistId))).get();

  // --- Track CRUD Operations ---
  Future<int> insertTrack(TracksCompanion track) => _db.into(_db.tracks).insert(track);

  Future<bool> updateTrack(Track track) => _db.update(_db.tracks).replace(track);

  Future<Track?> getTrackById(int id) =>
      (_db.select(_db.tracks)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<Track?> getTrackByUri(String uriPath) =>
      (_db.select(_db.tracks)..where((t) => t.uriPath.equals(uriPath))).getSingleOrNull();

  Future<List<Track>> getAllTracks() => _db.select(_db.tracks).get();

  // --- Playlist CRUD Operations ---
  Future<int> createPlaylist(PlaylistsCompanion playlist) =>
      _db.into(_db.playlists).insert(playlist);

  Future<void> addTrackToPlaylist(PlaylistTracksCompanion entry) =>
      _db.into(_db.playlistTracks).insert(entry);

  Future<List<PlaylistTrack>> getPlaylistTracks(int playlistId) =>
      (_db.select(_db.playlistTracks)
            ..where((pt) => pt.playlistId.equals(playlistId))
            ..orderBy([(pt) => OrderingTerm.asc(pt.position)]))
          .get();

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

  // --- PlayHistory CRUD Operations ---
  Future<int> recordPlayHistory(PlayHistoryCompanion entry) =>
      _db.into(_db.playHistory).insert(entry);

  Future<List<PlayHistoryEntry>> getRecentHistory({int limit = 50}) =>
      (_db.select(_db.playHistory)
            ..orderBy([(ph) => OrderingTerm.desc(ph.playedAt)])
            ..limit(limit))
          .get();
}
