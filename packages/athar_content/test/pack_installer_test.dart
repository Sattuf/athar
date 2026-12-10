import 'dart:io';
import 'dart:typed_data';

import 'package:athar_content/athar_content.dart';
import 'package:athar_core/athar_core.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

/// Builds a minimal pack file from the real schema and returns its bytes.
Uint8List buildPack({String packId = 'hijra', String version = '1.0.0', bool drafts = false, String? metaPackId}) {
  final dir = Directory.systemTemp.createTempSync('pack');
  final path = '${dir.path}${Platform.pathSeparator}p.db';
  final db = sqlite3.open(path);
  db.execute(File('../../content/db/content_schema.sql').readAsStringSync());
  final ins = db.prepare('INSERT INTO meta VALUES (?, ?)');
  for (final kv in {
    'pack_id': metaPackId ?? packId,
    'pack_version': version,
    'schema_version': '1',
    'include_drafts': '$drafts',
    'events': '["$packId"]',
  }.entries) {
    ins.execute([kv.key, kv.value]);
  }
  ins.close();
  db.execute("INSERT INTO events VALUES ('$packId', 't', 's', NULL, NULL, NULL, 0, 'approved')");
  db.close();
  final bytes = File(path).readAsBytesSync();
  dir.deleteSync(recursive: true);
  return bytes;
}

PackManifest manifestFor(Uint8List bytes, {String packId = 'hijra', String version = '1.0.0', bool drafts = false, String? sha}) => PackManifest(
      packId: packId,
      version: version,
      schemaVersion: 1,
      file: '$packId-$version.db',
      sha256Hex: sha ?? crypto.sha256.convert(bytes).toString(),
      bytes: bytes.length,
      includeDrafts: drafts,
      events: [packId],
    );

final class MemoryStore implements InstalledPackStore {
  final Map<String, InstalledPackRecord> rows = {};
  @override
  Future<InstalledPackRecord?> get(String packId) async => rows[packId];
  @override
  Future<List<InstalledPackRecord>> all() async => rows.values.toList();
  @override
  Future<void> put(InstalledPackRecord r) async => rows[r.packId] = r;
}

void main() {
  late Directory dir;
  late MemoryStore store;
  PackInstaller installer({bool allowDrafts = false}) => PackInstaller(packsDir: dir, store: store, allowDrafts: allowDrafts, clock: () => 42);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('packs');
    store = MemoryStore();
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Failure? failureOf(Result<Object?> r) => switch (r) { Err(:final failure) => failure, Ok() => null };

  test('installs a verified pack into packs/<id>/<id>-<version>.db and records it', () async {
    final bytes = buildPack();
    final r = await installer().installBundled(manifestFor(bytes), bytes);
    expect(r, isA<Ok<InstalledPackRecord>>());
    expect(store.rows['hijra']!.fileName, 'hijra/hijra-1.0.0.db');
    expect(File('${dir.path}/hijra/hijra-1.0.0.db').existsSync(), isTrue);
    final opened = switch (await installer().openInstalled()) { Ok(:final value) => value, Err() => fail('open failed') };
    final repo = SqliteContentRepository(opened);
    expect(repo.brokenPacks, isEmpty);
    expect(await repo.event('hijra'), isA<Ok<SiraEvent>>());
    for (final db in opened.values) {
      db.close();
    }
  });

  test('is idempotent for the same version and hash', () async {
    final bytes = buildPack();
    await installer().installBundled(manifestFor(bytes), bytes);
    store.rows['hijra'] = InstalledPackRecord(
        packId: 'hijra', version: '1.0.0', schemaVersion: 1, fileName: 'hijra/hijra-1.0.0.db', sha256: manifestFor(bytes).sha256Hex, bytes: bytes.length, installedAt: 1);
    final r = await installer().installBundled(manifestFor(bytes), bytes);
    expect(switch (r) { Ok(:final value) => value.installedAt, Err() => -1 }, 1); // untouched
  });

  test('refuses a sha256 mismatch and leaves no file', () async {
    final bytes = buildPack();
    final r = await installer().installBundled(manifestFor(bytes, sha: '0' * 64), bytes);
    expect(failureOf(r), isA<PackRejected>());
    expect(store.rows, isEmpty);
    expect(Directory('${dir.path}/hijra').existsSync(), isFalse);
  });

  test('refuses a pack whose meta disagrees with its manifest', () async {
    final bytes = buildPack(metaPackId: 'other');
    expect(failureOf(await installer().installBundled(manifestFor(bytes), bytes)), isA<PackRejected>());
  });

  test('a release build refuses draft packs; a debug build accepts them', () async {
    final bytes = buildPack(drafts: true);
    expect(failureOf(await installer().installBundled(manifestFor(bytes, drafts: true), bytes)), isA<PackRejected>());
    expect(await installer(allowDrafts: true).installBundled(manifestFor(bytes, drafts: true), bytes), isA<Ok<InstalledPackRecord>>());
    // the same installed draft pack is then never opened by a release build
    final opened = switch (await installer().openInstalled()) { Ok(:final value) => value, Err() => fail('open failed') };
    expect(opened, isEmpty);
  });

  test('a manifest that hides drafts is caught by the pack meta', () async {
    final bytes = buildPack(drafts: true);
    expect(failureOf(await installer().installBundled(manifestFor(bytes, drafts: false), bytes)), isA<PackRejected>());
  });

  test('never downgrades an installed newer version', () async {
    final newer = buildPack(version: '1.2.0');
    await installer().installBundled(manifestFor(newer, version: '1.2.0'), newer);
    final older = buildPack(version: '1.0.0');
    final r = await installer().installBundled(manifestFor(older, version: '1.0.0'), older);
    expect(switch (r) { Ok(:final value) => value.version, Err() => '' }, '1.2.0');
  });

  test('refuses ids and versions that could escape the packs directory', () async {
    final bytes = buildPack();
    expect(failureOf(await installer().installBundled(manifestFor(bytes, packId: '../evil'), bytes)), isA<PackRejected>());
    expect(failureOf(await installer().installBundled(manifestFor(bytes, version: '1.0.0/../../x'), bytes)), isA<PackRejected>());
  });

  test('semver order', () {
    expect(PackInstaller.compareVersions('1.2.0', '1.10.0'), lessThan(0));
    expect(PackInstaller.compareVersions('1.0.0-dev', '1.0.0'), lessThan(0));
    expect(PackInstaller.compareVersions('2.0.0', '1.9.9'), greaterThan(0));
    expect(PackInstaller.compareVersions('1.0.0', '1.0.0'), 0);
  });
}
