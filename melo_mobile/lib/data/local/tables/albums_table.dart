import 'package:drift/drift.dart';
import 'artists_table.dart';

/// Drift table definition for Albums.
@DataClassName('Album')
class Albums extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  IntColumn get releaseYear => integer().nullable()();
  TextColumn get coverArtPath => text().nullable()();
  IntColumn get artistId =>
      integer().nullable().references(Artists, #id, onDelete: KeyAction.setNull)();
}
