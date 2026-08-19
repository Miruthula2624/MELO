import 'package:drift/drift.dart';
import 'playlists_table.dart';
import 'tracks_table.dart';

/// Drift table definition for PlaylistTracks (Junction Table).
@DataClassName('PlaylistTrack')
class PlaylistTracks extends Table {
  IntColumn get playlistId =>
      integer().references(Playlists, #id, onDelete: KeyAction.cascade)();
  IntColumn get trackId =>
      integer().references(Tracks, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();

  @override
  Set<Column> get primaryKey => {playlistId, trackId};
}
