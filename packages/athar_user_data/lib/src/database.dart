import 'package:drift/drift.dart';

import 'tables.dart';

part 'database.g.dart'; // dart run build_runner build

@DriftDatabase(tables: [Profiles, Progress, Bookmarks, Sessions, InstalledPacks, Settings])
class UserDatabase extends _$UserDatabase {
  UserDatabase(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        beforeOpen: (details) async => customStatement('PRAGMA foreign_keys = ON'),
        // onUpgrade: add one step per version (stepByStep). Never edit a released step. Test with drift_dev schema dumps.
      );
}
