import 'package:drift/drift.dart';
import 'tracks_table.dart';

/// Drift table definition for Favorites.
@DataClassName('Favorite')
class Favorites extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get trackId =>
      integer().unique().references(Tracks, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
