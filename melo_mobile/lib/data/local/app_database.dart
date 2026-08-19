import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables/artists_table.dart';
import 'tables/albums_table.dart';
import 'tables/tracks_table.dart';
import 'tables/playlists_table.dart';
import 'tables/playlist_tracks_table.dart';
import 'tables/favorites_table.dart';
import 'tables/play_history_table.dart';

part 'app_database.g.dart';

/// Central Drift database class for MELO mobile client.
@DriftDatabase(tables: [
  Artists,
  Albums,
  Tracks,
  Playlists,
  PlaylistTracks,
  Favorites,
  PlayHistory,
])
class MeloLocalDatabase extends _$MeloLocalDatabase {
  /// Default production constructor using persistent SQLite file.
  MeloLocalDatabase() : super(_openConnection());

  /// Constructor for testing using in-memory or custom QueryExecutor.
  MeloLocalDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      beforeOpen: (details) async {
        // Enforce SQLite Foreign Key constraints for both production and tests
        await customStatement('PRAGMA foreign_keys = ON;');
      },
    );
  }
}

/// Opens connection to local SQLite database file in application documents directory.
LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'melo_local.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
