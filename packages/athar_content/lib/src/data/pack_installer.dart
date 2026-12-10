import 'dart:io';
import 'dart:typed_data';

import 'package:athar_core/athar_core.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:sqlite3/sqlite3.dart';

import 'pack_manifest.dart';

/// What the user DB remembers about an installed pack (table installed_packs).
final class InstalledPackRecord {
  const InstalledPackRecord({required this.packId, required this.version, required this.schemaVersion, required this.fileName,
      required this.sha256, required this.bytes, required this.installedAt});
  final String packId;
  final String version;
  final int schemaVersion;
  final String fileName; // relative to the packs directory: '<id>/<id>-<version>.db'
  final String sha256;
  final int bytes;
  final int installedAt; // unix ms UTC
}

/// Persistence for installed packs. Implemented over the user DB by the app; faked in tests.
abstract interface class InstalledPackStore {
  Future<InstalledPackRecord?> get(String packId);
  Future<List<InstalledPackRecord>> all();
  Future<void> put(InstalledPackRecord record);
}

/// Installs packs safely (ADR-0008 §3). Never throws; every refusal is a [PackRejected].
///
/// Layout: `<packsDir>/<pack_id>/<pack_id>-<version>.db`. File names are built here from a validated
/// pack id and version — `manifest.file` is never used as a path.
final class PackInstaller {
  PackInstaller({required this.packsDir, required this.store, required this.allowDrafts, int Function()? clock})
      : _now = clock ?? (() => DateTime.now().toUtc().millisecondsSinceEpoch);

  final Directory packsDir;
  final InstalledPackStore store;

  /// True only in debug/profile builds. A release build refuses any pack built with --include-drafts.
  final bool allowDrafts;
  final int Function() _now;

  static final _packId = RegExp(r'^[a-z0-9-]+$');
  static final _semver = RegExp(r'^(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.-]+))?$');
  static const maxBytes = 50 * 1024 * 1024;

  /// Installs a pack whose bytes ship in the app assets. Idempotent: an identical installed pack is kept,
  /// and a newer installed pack (from a later download) is never downgraded.
  Future<Result<InstalledPackRecord>> installBundled(PackManifest m, Uint8List bytes) async {
    final rejected = _checkManifest(m);
    if (rejected != null) return Err(rejected);
    try {
      final existing = await store.get(m.packId);
      if (existing != null) {
        final cmp = compareVersions(existing.version, m.version);
        final file = File(_path(existing.fileName));
        final present = await file.exists();
        final draftsOk = !present || allowDrafts || !_fileHasDrafts(file.path);
        if (present && draftsOk && (cmp > 0 || (cmp == 0 && existing.sha256 == m.sha256Hex))) return Ok(existing);
      }
      if (bytes.length != m.bytes) return Err(PackRejected('${m.packId}: size ${bytes.length} != ${m.bytes}'));
      if (crypto.sha256.convert(bytes).toString() != m.sha256Hex) return Err(PackRejected('${m.packId}: sha256 mismatch'));

      final tmpDir = Directory('${packsDir.path}${Platform.pathSeparator}.tmp');
      await tmpDir.create(recursive: true);
      final tmp = File('${tmpDir.path}${Platform.pathSeparator}${m.packId}-${m.version}.part');
      await tmp.writeAsBytes(bytes, flush: true);

      final metaProblem = _checkPackFile(tmp.path, m);
      if (metaProblem != null) {
        await tmp.delete();
        return Err(metaProblem);
      }

      final rel = '${m.packId}/${m.packId}-${m.version}.db';
      final dest = File(_path(rel));
      await dest.parent.create(recursive: true);
      if (await dest.exists()) await dest.delete(); // same version, not open yet at install time
      await tmp.rename(dest.path);

      final record = InstalledPackRecord(packId: m.packId, version: m.version, schemaVersion: m.schemaVersion, fileName: rel,
          sha256: m.sha256Hex, bytes: m.bytes, installedAt: _now());
      await store.put(record);
      await _pruneOld(m.packId, keep: dest.path);
      return Ok(record);
    } on Object catch (e) {
      return Err(StorageFailure('install ${m.packId}: $e'));
    }
  }

  /// Opens every installed pack read-only, re-checking drafts policy and file presence.
  Future<Result<Map<String, Database>>> openInstalled() async {
    try {
      final out = <String, Database>{};
      for (final r in await store.all()) {
        final f = File(_path(r.fileName));
        if (!await f.exists()) continue;
        if (!allowDrafts && _fileHasDrafts(f.path)) continue; // the file's own meta is the authority
        final db = sqlite3.open(f.path, mode: OpenMode.readOnly);
        db.execute('PRAGMA trusted_schema = OFF');
        out[r.packId] = db;
      }
      return Ok(out);
    } on Object catch (e) {
      return Err(StorageFailure('open packs: $e'));
    }
  }

  String _path(String rel) => '${packsDir.path}${Platform.pathSeparator}${rel.replaceAll('/', Platform.pathSeparator)}';

  Failure? _checkManifest(PackManifest m) {
    if (!_packId.hasMatch(m.packId)) return PackRejected('bad pack id ${m.packId}');
    if (!_semver.hasMatch(m.version)) return PackRejected('${m.packId}: bad version ${m.version}');
    if (!m.isSupported) return PackRejected('${m.packId}: schema ${m.schemaVersion} > ${PackManifest.supportedSchemaVersion}');
    if (m.includeDrafts && !allowDrafts) return PackRejected('${m.packId}: draft pack refused in a release build');
    if (m.bytes <= 0 || m.bytes > maxBytes) return PackRejected('${m.packId}: size ${m.bytes} out of range');
    return null;
  }

  /// The pack's own meta must agree with the manifest that described it.
  Failure? _checkPackFile(String path, PackManifest m) {
    Database? db;
    try {
      db = sqlite3.open(path, mode: OpenMode.readOnly);
      db.execute('PRAGMA trusted_schema = OFF');
      final check = db.select('PRAGMA quick_check').first.values.first;
      if (check != 'ok') return PackRejected('${m.packId}: quick_check $check');
      final meta = {for (final r in db.select('SELECT key, value FROM meta')) r['key'] as String: r['value'] as String};
      if (meta['pack_id'] != m.packId) return PackRejected('${m.packId}: meta.pack_id ${meta['pack_id']}');
      if (meta['schema_version'] != '${m.schemaVersion}') return PackRejected('${m.packId}: meta.schema_version mismatch');
      final drafts = meta['include_drafts'] == 'true';
      if (drafts != m.includeDrafts) return PackRejected('${m.packId}: meta.include_drafts mismatch');
      if (drafts && !allowDrafts) return PackRejected('${m.packId}: draft pack refused in a release build');
      return null;
    } on Object catch (e) {
      return PackRejected('${m.packId}: unreadable ($e)');
    } finally {
      db?.close();
    }
  }

  /// True when the pack says it was built with --include-drafts (or cannot be read: fail closed).
  static bool _fileHasDrafts(String path) {
    Database? db;
    try {
      db = sqlite3.open(path, mode: OpenMode.readOnly);
      final r = db.select("SELECT value FROM meta WHERE key = 'include_drafts'");
      return r.isEmpty || r.first['value'] != 'false';
    } on Object {
      return true;
    } finally {
      db?.close();
    }
  }

  /// Whether any opened pack is a draft pack — drives the «نسخة معاينة» banner.
  static bool hasDrafts(Iterable<Database> packs) {
    for (final db in packs) {
      try {
        final r = db.select("SELECT value FROM meta WHERE key = 'include_drafts'");
        if (r.isEmpty || r.first['value'] != 'false') return true;
      } on Object {
        return true;
      }
    }
    return false;
  }

  Future<void> _pruneOld(String packId, {required String keep}) async {
    final dir = Directory('${packsDir.path}${Platform.pathSeparator}$packId');
    await for (final e in dir.list()) {
      if (e is File && e.path != keep && e.path.endsWith('.db')) {
        try {
          await e.delete();
        } on FileSystemException {
          // still open (Windows): removed on a later start
        }
      }
    }
  }

  /// Semver order; a pre-release sorts before its release. Unparseable versions sort first.
  static int compareVersions(String a, String b) {
    final ma = _semver.firstMatch(a), mb = _semver.firstMatch(b);
    if (ma == null || mb == null) return (ma == null ? 0 : 1) - (mb == null ? 0 : 1);
    for (var i = 1; i <= 3; i++) {
      final c = int.parse(ma.group(i)!).compareTo(int.parse(mb.group(i)!));
      if (c != 0) return c;
    }
    final pa = ma.group(4), pb = mb.group(4);
    if (pa == pb) return 0;
    if (pa == null) return 1;
    if (pb == null) return -1;
    return pa.compareTo(pb);
  }
}
