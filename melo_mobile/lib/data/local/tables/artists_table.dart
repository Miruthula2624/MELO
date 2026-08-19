import 'package:drift/drift.dart';

/// Drift table definition for Artists.
@DataClassName('Artist')
class Artists extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().unique()();
  TextColumn get bio => text().nullable()();
  TextColumn get imagePath => text().nullable()();
}
