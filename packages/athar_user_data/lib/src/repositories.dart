// User repositories (DB-05). Features see these interfaces and plain value types — never Drift classes.
import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';

import 'database.dart';

enum ProfileLevel { young, kids, teen, adult }

final class Profile {
  const Profile({required this.id, required this.displayName, required this.level, required this.createdAt});
  final String id;
  final String displayName;
  final ProfileLevel level;
  final int createdAt;
  bool get isKid => level != ProfileLevel.adult;
}

enum ProgressKind { item, scene, station, poem, game }

final class ProgressEntry {
  const ProgressEntry({required this.contentId, required this.kind, required this.completed, required this.stars, required this.updatedAt});
  final String contentId;
  final ProgressKind kind;
  final bool completed;
  final int stars; // 0–3
  final int updatedAt;
}

abstract interface class ProfilesRepository {
  Future<List<Profile>> all();
  Future<Profile?> byId(String id);
  Future<Profile> create({required String displayName, required ProfileLevel level});
  Future<void> setLevel(String id, ProfileLevel level);
  Future<void> archive(String id);
}

abstract interface class ProgressRepository {
  Future<List<ProgressEntry>> forProfile(String profileId);
  Stream<List<ProgressEntry>> watchProgress(String profileId);

  /// Never lowers a state: completed stays completed, stars keep their maximum.
  Future<void> record(String profileId, String contentId, ProgressKind kind, {bool completed = false, int stars = 0});
}

abstract interface class BookmarksRepository {
  Stream<List<String>> watchBookmarks(String profileId);
  Future<bool> toggle(String profileId, String contentId);
}

abstract interface class SessionsRepository {
  Future<void> add(String profileId, String activity, {required int startedAt, required int durationMs});

  /// Total time since [sinceMs] (unix ms UTC), for the parent dashboard.
  Future<Duration> totalSince(String profileId, int sinceMs);
  Future<int> countSince(String profileId, String activityPrefix, int sinceMs);
}

/// JSON-valued key/value settings. Device-wide; keys are documented in [SettingKeys].
abstract interface class SettingsRepository {
  Future<T?> read<T>(String key);
  Future<void> write(String key, Object? value);
  Stream<Map<String, Object?>> watchAll();
}

final class InstalledPackInfo {
  const InstalledPackInfo({required this.packId, required this.version, required this.schemaVersion, required this.fileName,
      required this.sha256, required this.bytes, required this.installedAt});
  final String packId;
  final String version;
  final int schemaVersion;
  final String fileName;
  final String sha256;
  final int bytes;
  final int installedAt;
}

/// Which content packs are installed (table installed_packs). Only verified packs are recorded.
abstract interface class InstalledPacksRepository {
  Future<InstalledPackInfo?> installed(String packId);
  Future<List<InstalledPackInfo>> allInstalled();
  Future<void> saveInstalled(InstalledPackInfo info);
}

abstract final class SettingKeys {
  static const activeProfile = 'active_profile';
  static const theme = 'theme'; // 'system' | 'light' | 'dark'
  static const textScale = 'text_scale'; // double, 0.9–1.4
  static const reduceMotion = 'reduce_motion'; // bool
  static const narrator = 'narrator'; // bool
  static const readingSpeed = 'reading_speed'; // double, 0.75–1.5
  static const currentEvent = 'current_event'; // content event id the reader is on (a pack may be gone: fall back)
  static const kidsEvent = 'kids_event'; // the story the kids' screens show (an event with scenes); same fallback
}

/// One object that implements every repository over a [UserDatabase].
final class DriftUserRepositories
    implements ProfilesRepository, ProgressRepository, BookmarksRepository, SessionsRepository, SettingsRepository, InstalledPacksRepository {
  DriftUserRepositories(this._db, {int Function()? clock, String Function()? newId})
      : _now = clock ?? (() => DateTime.now().toUtc().millisecondsSinceEpoch),
        _newId = newId ?? _uuidV4;

  final UserDatabase _db;
  final int Function() _now;
  final String Function() _newId;

  // ── profiles ────────────────────────────────────────────────────────────
  Profile _profile(ProfileRow r) =>
      Profile(id: r.id, displayName: r.displayName, level: ProfileLevel.values.byName(r.level), createdAt: r.createdAt);

  @override
  Future<List<Profile>> all() async {
    final rows = await (_db.select(_db.profiles)
          ..where((p) => p.archived.equals(false))
          ..orderBy([(p) => OrderingTerm.asc(p.createdAt)]))
        .get();
    return rows.map(_profile).toList();
  }

  @override
  Future<Profile?> byId(String id) async {
    final r = await (_db.select(_db.profiles)..where((p) => p.id.equals(id))).getSingleOrNull();
    return r == null ? null : _profile(r);
  }

  @override
  Future<Profile> create({required String displayName, required ProfileLevel level}) async {
    final name = displayName.trim().isEmpty ? 'قارئ' : displayName.trim();
    final p = Profile(id: _newId(), displayName: name.length > 40 ? name.substring(0, 40) : name, level: level, createdAt: _now());
    await _db.into(_db.profiles).insert(ProfilesCompanion.insert(id: p.id, displayName: p.displayName, level: level.name, createdAt: p.createdAt));
    return p;
  }

  @override
  Future<void> setLevel(String id, ProfileLevel level) =>
      (_db.update(_db.profiles)..where((p) => p.id.equals(id))).write(ProfilesCompanion(level: Value(level.name)));

  @override
  Future<void> archive(String id) =>
      (_db.update(_db.profiles)..where((p) => p.id.equals(id))).write(const ProfilesCompanion(archived: Value(true)));

  // ── progress ────────────────────────────────────────────────────────────
  ProgressEntry _entry(ProgressRow r) => ProgressEntry(
      contentId: r.contentId, kind: ProgressKind.values.byName(r.kind), completed: r.state == 'completed', stars: r.stars, updatedAt: r.updatedAt);

  SimpleSelectStatement<$ProgressTable, ProgressRow> _progressOf(String profileId) =>
      _db.select(_db.progress)..where((p) => p.profileId.equals(profileId))..orderBy([(p) => OrderingTerm.asc(p.updatedAt)]);

  @override
  Future<List<ProgressEntry>> forProfile(String profileId) async => (await _progressOf(profileId).get()).map(_entry).toList();

  @override
  Stream<List<ProgressEntry>> watchProgress(String profileId) => _progressOf(profileId).watch().map((rows) => rows.map(_entry).toList());

  @override
  Future<void> record(String profileId, String contentId, ProgressKind kind, {bool completed = false, int stars = 0}) =>
      _db.transaction(() async {
        final old = await (_db.select(_db.progress)..where((p) => p.profileId.equals(profileId) & p.contentId.equals(contentId)))
            .getSingleOrNull();
        final done = completed || old?.state == 'completed';
        final best = [stars.clamp(0, 3), old?.stars ?? 0].reduce((a, b) => a > b ? a : b);
        await _db.into(_db.progress).insertOnConflictUpdate(ProgressCompanion.insert(
              profileId: profileId, contentId: contentId, kind: kind.name, state: done ? 'completed' : 'started',
              stars: Value(best), updatedAt: _now(),
            ));
      });

  // ── bookmarks ───────────────────────────────────────────────────────────
  @override
  Stream<List<String>> watchBookmarks(String profileId) => (_db.select(_db.bookmarks)
        ..where((b) => b.profileId.equals(profileId))
        ..orderBy([(b) => OrderingTerm.desc(b.createdAt)]))
      .watch()
      .map((rows) => [for (final r in rows) r.contentId]);

  @override
  Future<bool> toggle(String profileId, String contentId) => _db.transaction(() async {
        final where = _db.delete(_db.bookmarks)..where((b) => b.profileId.equals(profileId) & b.contentId.equals(contentId));
        if (await where.go() > 0) return false;
        await _db.into(_db.bookmarks).insert(BookmarksCompanion.insert(profileId: profileId, contentId: contentId, createdAt: _now()));
        return true;
      });

  // ── sessions ────────────────────────────────────────────────────────────
  @override
  Future<void> add(String profileId, String activity, {required int startedAt, required int durationMs}) => _db.into(_db.sessions).insert(
      SessionsCompanion.insert(profileId: profileId, activity: activity, startedAt: startedAt, durationMs: durationMs < 0 ? 0 : durationMs));

  @override
  Future<Duration> totalSince(String profileId, int sinceMs) async {
    final sum = _db.sessions.durationMs.sum();
    final row = await (_db.selectOnly(_db.sessions)
          ..addColumns([sum])
          ..where(_db.sessions.profileId.equals(profileId) & _db.sessions.startedAt.isBiggerOrEqualValue(sinceMs)))
        .getSingle();
    return Duration(milliseconds: row.read(sum) ?? 0);
  }

  @override
  Future<int> countSince(String profileId, String activityPrefix, int sinceMs) async {
    final n = _db.sessions.id.count();
    final row = await (_db.selectOnly(_db.sessions)
          ..addColumns([n])
          ..where(_db.sessions.profileId.equals(profileId) &
              _db.sessions.startedAt.isBiggerOrEqualValue(sinceMs) &
              _db.sessions.activity.like('${activityPrefix.replaceAll('%', '')}%')))
        .getSingle();
    return row.read(n) ?? 0;
  }

  // ── settings ────────────────────────────────────────────────────────────
  @override
  Future<T?> read<T>(String key) async {
    final r = await (_db.select(_db.settings)..where((s) => s.key.equals(key))).getSingleOrNull();
    if (r == null) return null;
    final v = jsonDecode(r.value);
    return v is T ? v : null;
  }

  @override
  Future<void> write(String key, Object? value) =>
      _db.into(_db.settings).insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: jsonEncode(value)));

  @override
  Stream<Map<String, Object?>> watchAll() =>
      _db.select(_db.settings).watch().map((rows) => {for (final r in rows) r.key: jsonDecode(r.value)});

  // ── installed packs ─────────────────────────────────────────────────────
  InstalledPackInfo _pack(InstalledPackRow r) => InstalledPackInfo(packId: r.packId, version: r.version, schemaVersion: r.schemaVersion,
      fileName: r.fileName, sha256: r.sha256, bytes: r.bytes, installedAt: r.installedAt);

  @override
  Future<InstalledPackInfo?> installed(String packId) async {
    final r = await (_db.select(_db.installedPacks)..where((p) => p.packId.equals(packId) & p.verified.equals(true))).getSingleOrNull();
    return r == null ? null : _pack(r);
  }

  @override
  Future<List<InstalledPackInfo>> allInstalled() async =>
      (await (_db.select(_db.installedPacks)..where((p) => p.verified.equals(true))).get()).map(_pack).toList();

  @override
  Future<void> saveInstalled(InstalledPackInfo i) => _db.into(_db.installedPacks).insertOnConflictUpdate(InstalledPacksCompanion.insert(
      packId: i.packId, version: i.version, schemaVersion: i.schemaVersion, fileName: i.fileName, sha256: i.sha256,
      bytes: i.bytes, installedAt: i.installedAt, verified: true));

  static String _uuidV4() {
    final rnd = Random.secure();
    final b = List<int>.generate(16, (_) => rnd.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }
}
