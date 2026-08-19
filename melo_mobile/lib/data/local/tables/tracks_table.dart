import 'package:drift/drift.dart';
import 'artists_table.dart';
import 'albums_table.dart';

/// Drift table definition for Tracks.
@DataClassName('Track')
class Tracks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get uriPath => text().unique()();
  IntColumn get trackNumber => integer().nullable()();
  IntColumn get durationMs => integer().nullable()();
  TextColumn get format => text().nullable()();
  IntColumn get bitrate => integer().nullable()();
  IntColumn get fileSize => integer()();
  DateTimeColumn get lastModified => dateTime()();
  BoolColumn get isAvailable => boolean().withDefault(const Constant(true))();
  IntColumn get artistId =>
      integer().nullable().references(Artists, #id, onDelete: KeyAction.setNull)();
  IntColumn get albumId =>
      integer().nullable().references(Albums, #id, onDelete: KeyAction.setNull)();
}
