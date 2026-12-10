// Drift check() constraints reference their own column by design.
// ignore_for_file: recursive_getters
// USER database — lives forever on the device, survives every content update.
// Rules (docs/DATA_MODEL.md): never store content text here, only stable content IDs;
// every schema change = schemaVersion + 1 with a migration step AND a migration test.
import 'package:drift/drift.dart';

/// A person using the app on this device. The adult reader is also a profile (level = adult).
@DataClassName('ProfileRow')
class Profiles extends Table {
  TextColumn get id => text()(); // uuid v4
  TextColumn get displayName => text().withLength(min: 1, max: 40)();
  TextColumn get level => text().check(level.isIn(['young', 'kids', 'teen', 'adult']))();
  IntColumn get createdAt => integer()(); // unix ms, UTC
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  @override
  Set<Column> get primaryKey => {id};
}

/// Progress on any content unit (item, scene, station, poem). content_id is a global content ID.
@DataClassName('ProgressRow')
class Progress extends Table {
  TextColumn get profileId => text().references(Profiles, #id, onDelete: KeyAction.cascade)();
  TextColumn get contentId => text()(); // e.g. 'hijra.scene.2' — may point to a pack not installed: handle as "unknown"
  TextColumn get kind => text().check(kind.isIn(['item', 'scene', 'station', 'poem', 'game']))();
  TextColumn get state => text().check(state.isIn(['started', 'completed']))();
  IntColumn get stars => integer().withDefault(const Constant(0)).check(stars.isBetweenValues(0, 3))();
  IntColumn get updatedAt => integer()();
  @override
  Set<Column> get primaryKey => {profileId, contentId};
}

@DataClassName('BookmarkRow')
class Bookmarks extends Table {
  TextColumn get profileId => text().references(Profiles, #id, onDelete: KeyAction.cascade)();
  TextColumn get contentId => text()();
  IntColumn get createdAt => integer()();
  @override
  Set<Column> get primaryKey => {profileId, contentId};
}

/// Time spent, for the parent dashboard ("18 minutes this week"). Append-only.
@DataClassName('SessionRow')
class Sessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get profileId => text().references(Profiles, #id, onDelete: KeyAction.cascade)();
  TextColumn get activity => text()(); // 'story:hijra.scene.2', 'game:order', 'read:hijra'
  IntColumn get startedAt => integer()();
  IntColumn get durationMs => integer().check(durationMs.isBiggerOrEqualValue(0))();
}

/// Installed content packs. The app opens ONLY packs listed here with verified = true.
@DataClassName('InstalledPackRow')
class InstalledPacks extends Table {
  TextColumn get packId => text()();
  TextColumn get version => text()();
  IntColumn get schemaVersion => integer()();
  TextColumn get fileName => text()();
  TextColumn get sha256 => text()();
  IntColumn get bytes => integer()();
  IntColumn get installedAt => integer()();
  BoolColumn get verified => boolean()();
  @override
  Set<Column> get primaryKey => {packId};
}

/// Key–value settings (narrator on, reduce motion, theme, text scale, parent-lock...). Values are JSON strings.
@DataClassName('SettingRow')
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  @override
  Set<Column> get primaryKey => {key};
}
