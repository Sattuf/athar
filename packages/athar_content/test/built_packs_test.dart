import 'dart:io';

import 'package:athar_content/athar_content.dart';
import 'package:athar_core/athar_core.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

/// Opens the packs really built by tools/build_pack.py into the app's assets, if any were built
/// (they are never committed). Checks what the fixture tests cannot: many real packs at once.
void main() {
  final dir = Directory('../../apps/athar/assets/packs');
  final files = dir.existsSync() ? (dir.listSync().whereType<File>().where((f) => f.path.endsWith('.db')).toList()) : <File>[];

  test('every built pack opens, events come in Sira order, each has items and a source', () async {
    final packs = {for (final f in files) f.uri.pathSegments.last: sqlite3.open(f.path, mode: OpenMode.readOnly)};
    final repo = SqliteContentRepository(packs);
    expect(repo.brokenPacks, isEmpty);

    final events = switch (await repo.events()) { Ok(:final value) => value, Err(:final failure) => fail(failure.debugMessage) };
    expect(events, hasLength(files.length));
    final keys = events.map((e) => e.sortKey).toList();
    expect(keys, [...keys]..sort(), reason: 'events() must follow sort_key');
    expect(keys.toSet(), hasLength(keys.length), reason: 'two events at the same place in the Sira');

    for (final e in events) {
      final items = switch (await repo.items(e.id)) { Ok(:final value) => value, Err(:final failure) => fail('${e.id}: ${failure.debugMessage}') };
      expect(items, isNotEmpty, reason: e.id);
      expect(items.every((i) => i.refs.isNotEmpty), isTrue, reason: '${e.id}: an item without refs');
    }

    // search reaches every pack: a name from the first event and one from the last
    final first = switch (await repo.search('حليمة')) { Ok(:final value) => value, Err() => <SearchHit>[] };
    final last = switch (await repo.search('الرفيق الأعلى')) { Ok(:final value) => value, Err() => <SearchHit>[] };
    if (events.any((e) => e.id == 'mawlid')) expect(first, isNotEmpty);
    if (events.any((e) => e.id == 'wafat')) expect(last, isNotEmpty);
    for (final db in packs.values) {
      db.dispose();
    }
  }, skip: files.length < 2 ? 'build the packs first: python tools/build_pack.py content/events/<id> apps/athar/assets/packs --include-drafts' : false);
}
