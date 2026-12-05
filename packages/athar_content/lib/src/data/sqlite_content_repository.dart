import 'dart:convert';

import 'package:athar_core/athar_core.dart';
import 'package:sqlite3/sqlite3.dart';

import '../domain/content_repository.dart';
import '../domain/entities.dart';

/// Reads one or more installed content packs (read-only). The SQL schema is owned by
/// content/db/content_schema.sql and built by tools/build_pack.py — do not create tables here.
final class SqliteContentRepository implements ContentRepository {
  SqliteContentRepository(this._packs);

  /// One open read-only database per installed pack, keyed by pack id.
  final Map<String, Database> _packs;

  static Database openPack(String path) => sqlite3.open(path, mode: OpenMode.readOnly);

  Database? _db(String eventId) => _packs[eventId];

  Result<T> _guard<T>(T Function() f) {
    try {
      return Ok(f());
    } on SqliteException catch (e) {
      return Err(PackCorrupt(e.toString()));
    }
  }

  List<SourceRef> _refs(Database db, String ownerId) => [
        for (final r in db.select('SELECT source_id, vol, page, url FROM refs WHERE owner_id = ? ORDER BY id', [ownerId]))
          SourceRef(sourceId: r['source_id'] as String, vol: r['vol'] as int, page: r['page'] as int, url: r['url'] as String?),
      ];

  @override
  Future<Result<List<SiraEvent>>> events() async {
    final out = <SiraEvent>[];
    for (final id in _packs.keys) {
      final r = await event(id);
      if (r case Ok(:final value)) out.add(value);
    }
    return Ok(out);
  }

  @override
  Future<Result<SiraEvent>> event(String eventId) async {
    final db = _db(eventId);
    if (db == null) return Err(PackMissing(eventId));
    return _guard(() {
      final e = db.select('SELECT * FROM events WHERE id = ?', [eventId]).first;
      final sections = [
        for (final s in db.select('SELECT id, title, ord FROM sections WHERE event_id = ? ORDER BY ord', [eventId]))
          Section(id: s['id'] as String, title: s['title'] as String, order: s['ord'] as int),
      ];
      return SiraEvent(
        id: eventId, title: e['title'] as String, summary: e['summary'] as String, summaryRefs: _refs(db, eventId),
        dateHijri: e['date_hijri'] as String?, dateGregorian: e['date_gregorian'] as String?, sections: sections,
      );
    });
  }

  @override
  Future<Result<List<NarrationItem>>> items(String eventId, {ReadingLevel level = ReadingLevel.adult}) async {
    final db = _db(eventId);
    if (db == null) return Err(PackMissing(eventId));
    final kidsOnly = level != ReadingLevel.adult;
    return _guard(() => [
          for (final r in db.select(
              'SELECT * FROM items WHERE event_id = ? ${kidsOnly ? 'AND kids_allowed = 1' : ''} ORDER BY ord', [eventId]))
            NarrationItem(
              id: r['id'] as String, eventId: eventId, sectionId: r['section_id'] as String, order: r['ord'] as int,
              text: r['text'] as String, quote: r['quote'] as String, layer: Layer.values.byName(r['layer'] as String),
              kidsAllowed: (r['kids_allowed'] as int) == 1, refs: _refs(db, r['id'] as String),
            ),
        ]);
  }

  @override
  Future<Result<List<Person>>> people(String eventId) async {
    final db = _db(eventId);
    if (db == null) return Err(PackMissing(eventId));
    return _guard(() => [
          for (final r in db.select('SELECT id, name, honorific FROM people ORDER BY rowid'))
            Person(id: r['id'] as String, name: r['name'] as String, honorific: r['honorific'] as String?),
        ]);
  }

  @override
  Future<Result<List<Place>>> places(String eventId) async {
    final db = _db(eventId);
    if (db == null) return Err(PackMissing(eventId));
    return _guard(() => [
          for (final r in db.select('SELECT * FROM places ORDER BY rowid'))
            Place(id: r['id'] as String, name: r['name'] as String, lat: r['lat'] as double?, lng: r['lng'] as double?,
                coordsApproximate: r['coords_status'] != 'verified'),
        ]);
  }

  @override
  Future<Result<List<RouteStation>>> route(String eventId) async {
    final db = _db(eventId);
    if (db == null) return Err(PackMissing(eventId));
    return _guard(() => [
          for (final r in db.select('SELECT * FROM route_stations WHERE event_id = ? ORDER BY ord', [eventId]))
            RouteStation(order: r['ord'] as int, names: (jsonDecode(r['names'] as String) as List).cast<String>(),
                lat: r['lat'] as double?, lng: r['lng'] as double?),
        ]);
  }

  @override
  Future<Result<List<Scene>>> scenes(String eventId) async {
    final db = _db(eventId);
    if (db == null) return Err(PackMissing(eventId));
    return _guard(() => [
          for (final s in db.select('SELECT * FROM scenes WHERE event_id = ? ORDER BY ord', [eventId]))
            Scene(
              id: s['id'] as String, order: s['ord'] as int, title: s['title'] as String,
              imageAsset: s['image_asset'] as String?, audioAsset: s['audio_asset'] as String?,
              texts: {
                for (final t in db.select('SELECT level, text FROM scene_texts WHERE scene_id = ?', [s['id']]))
                  ReadingLevel.values.byName(t['level'] as String): t['text'] as String,
              },
            ),
        ]);
  }

  @override
  Future<Result<List<SearchHit>>> search(String query, {int limit = 50}) async {
    final match = ftsMatch(query);
    final short = searchQueryTokens(query).where((t) => t.length < 3).toList();
    final hits = <SearchHit>[];
    for (final db in _packs.values) {
      final r = _guard(() {
        final rows = match.isNotEmpty
            ? db.select('SELECT kind, target_id, norm FROM search WHERE search MATCH ? LIMIT ?', [match, limit])
            : db.select('SELECT kind, target_id, norm FROM search LIMIT ?', [limit * 20]);
        return [
          for (final row in rows)
            if (short.every((t) => (row['norm'] as String).contains(t)))
              SearchHit(kind: row['kind'] as String, targetId: row['target_id'] as String),
        ];
      });
      if (r case Ok(:final value)) hits.addAll(value);
    }
    return Ok(hits.take(limit).toList());
  }
}
