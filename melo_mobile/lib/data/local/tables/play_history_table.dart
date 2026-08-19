import 'package:drift/drift.dart';
import 'tracks_table.dart';

/// Drift table definition for PlayHistory.
@DataClassName('PlayHistoryEntry')
class PlayHistory extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get trackId =>
      integer().references(Tracks, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get playedAt => dateTime()();
  RealColumn get completionPercentage =>
      real().withDefault(const Constant(1.0))();
}
