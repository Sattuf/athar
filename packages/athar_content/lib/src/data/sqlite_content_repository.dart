import 'dart:convert';

import 'package:athar_core/athar_core.dart';
import 'package:sqlite3/sqlite3.dart';

import '../domain/content_repository.dart';
import '../domain/entities.dart';

/// Reads one or more installed content packs (read-only). The SQL schema is owned by
/// content/db/content_schema.sql and built by tools/build_pack.py — do not create tables here.
final class SqliteContentRepository implements ContentRepository {
  /// [packs]: one open read-only database per installed pack, keyed by pack id.
  /// Events are mapped to packs from each pack's own `events` table — a pack may hold
  /// several events, and its id need not equal any event id (ADR-0008 §1).
  SqliteContentRepository(Map<String, Database> packs) : _packs = Map.unmodifiable(packs) {
    for (final MapEntry(key: packId, value: db) in _packs.entries) {
      try {
        for (final r in db.select('SELECT id FROM events ORDER BY sort_key, id')) {
          _byEvent.putIfAbsent(r['id'] as String, () => db);
        }
      } on Object catch (e) {
        _broken[packId] = e.toString(); // unreadable pack: its events are simply absent
      }
    }
  }

  final Map<String, Database> _packs;
  final Map<String, Database> _byEvent = {};
  final Map<String, String> _broken = {};

  /// Pack ids that could not be read when the repository was built (for diagnostics).
  Map<String, String> get brokenPacks => Map.unmodifiable(_broken);

  static Database openPack(String path) => sqlite3.open(path, mode: OpenMode.readOnly);

  Database? _db(String eventId) => _byEvent[eventId];

  /// No exception crosses this boundary (ARCHITECTURE §3): a malformed row, an unknown
  /// enum value or a SQLite error all become [PackCorrupt].
  Result<T> _guard<T>(T Function() f) {
    try {
      return Ok(f());
    } on Object catch (e) {
      return Err(PackCorrupt(e.toString()));
    }
  }

  /// Runs [f] on an event's pack; [PackMissing] when no installed pack holds the event.
  Future<Result<T>> _onEvent<T>(String eventId, T Function(Database db) f) async {
    final db = _db(eventId);
    if (db == null) return Err(PackMissing(eventId));
    return _guard(() => f(db));
  }

  /// Looks a single row up across all packs; [NotFound] when no pack has it.
  Future<Result<T>> _findOne<T>(String id, T? Function(Database db) f) async {
    Failure? firstFailure;
    for (final db in _packs.values) {
      switch (_guard(() => f(db))) {
        case Ok(value: final T v):
          return Ok(v);
        case Err(:final failure):
          firstFailure ??= failure; // keep looking: another pack may hold the row
        case Ok():
          break;
      }
    }
    return Err(firstFailure ?? NotFound(id));
  }

  List<SourceRef> _refs(Database db, String ownerId) => [
        for (final r in db.select('SELECT source_id, vol, page, url FROM refs WHERE owner_id = ? ORDER BY id', [ownerId]))
          SourceRef(sourceId: r['source_id'] as String, vol: r['vol'] as int, page: r['page'] as int, url: r['url'] as String?),
      ];

  NarrationItem _item(Database db, Row r) => NarrationItem(
        id: r['id'] as String, eventId: r['event_id'] as String, sectionId: r['section_id'] as String, order: r['ord'] as int,
        text: r['text'] as String, quote: r['quote'] as String, layer: Layer.values.byName(r['layer'] as String),
        kidsAllowed: (r['kids_allowed'] as int) == 1, refs: _refs(db, r['id'] as String),
      );

  static String _kidsClause(ReadingLevel level, [String alias = '']) =>
      level == ReadingLevel.adult ? '' : 'AND ${alias}kids_allowed = 1';

  @override
  Future<Result<List<SiraEvent>>> events() async {
    final out = <SiraEvent>[];
    for (final id in _byEvent.keys) {
      final r = await event(id);
      if (r case Ok(:final value)) out.add(value);
    }
    out.sort((a, b) => a.sortKey != b.sortKey ? a.sortKey.compareTo(b.sortKey) : a.id.compareTo(b.id)); // the Sira's order, across packs
    return Ok(out);
  }

  @override
  Future<Result<SiraEvent>> event(String eventId) async {
    final r = await _onEvent<SiraEvent?>(eventId, (db) {
      final rows = db.select('SELECT * FROM events WHERE id = ?', [eventId]);
      if (rows.isEmpty) return null;
      final e = rows.first;
      final sections = [
        for (final s in db.select('SELECT id, title, ord FROM sections WHERE event_id = ? ORDER BY ord', [eventId]))
          Section(id: s['id'] as String, title: s['title'] as String, order: s['ord'] as int),
      ];
      return SiraEvent(
        id: eventId, title: e['title'] as String, summary: e['summary'] as String, summaryRefs: _refs(db, eventId),
        dateHijri: e['date_hijri'] as String?, dateGregorian: e['date_gregorian'] as String?, sections: sections,
        sortKey: e['sort_key'] as int? ?? 0,
      );
    });
    return switch (r) {
      Ok(value: final SiraEvent v) => Ok(v),
      Ok() => Err(NotFound(eventId)),
      Err(:final failure) => Err(failure),
    };
  }

  @override
  Future<Result<List<NarrationItem>>> items(String eventId, {ReadingLevel level = ReadingLevel.adult}) =>
      _onEvent(eventId, (db) => [
            for (final r in db.select('SELECT * FROM items WHERE event_id = ? ${_kidsClause(level)} ORDER BY ord', [eventId])) _item(db, r),
          ]);

  @override
  Future<Result<NarrationItem>> item(String itemId, {ReadingLevel level = ReadingLevel.adult}) => _findOne(itemId, (db) {
        final rows = db.select('SELECT * FROM items WHERE id = ? ${_kidsClause(level)}', [itemId]);
        return rows.isEmpty ? null : _item(db, rows.first);
      });

  Person _person(Database db, Row r) =>
      Person(id: r['id'] as String, name: r['name'] as String, honorific: r['honorific'] as String?, lineage: _lineage(db, r['id'] as String));

  Lineage? _lineage(Database db, String personId) {
    if (!_has(db, 'person_lineage')) return null; // packs built before lineages
    final rows = db.select('SELECT * FROM person_lineage WHERE person_id = ?', [personId]);
    if (rows.isEmpty) return null;
    final r = rows.first;
    return Lineage(
      isNasab: r['kind'] == 'nasab',
      quote: r['quote'] as String,
      layer: Layer.values.byName(r['layer'] as String),
      ref: SourceRef(sourceId: r['source_id'] as String, vol: r['vol'] as int, page: r['page'] as int),
      note: r['note'] as String?,
    );
  }

  @override
  Future<Result<List<Person>>> people(String eventId) =>
      _onEvent(eventId, (db) => [for (final r in db.select('SELECT id, name, honorific FROM people ORDER BY rowid')) _person(db, r)]);

  @override
  Future<Result<Person>> person(String personId) => _findOne(personId, (db) {
        final rows = db.select('SELECT id, name, honorific FROM people WHERE id = ?', [personId]);
        return rows.isEmpty ? null : _person(db, rows.first);
      });

  @override
  Future<Result<List<NarrationItem>>> itemsForPerson(String personId, {ReadingLevel level = ReadingLevel.adult}) async {
    final out = <NarrationItem>[];
    for (final db in _packs.values) {
      final r = _guard(() => [
            for (final row in db.select(
                'SELECT i.* FROM items i JOIN item_people ip ON ip.item_id = i.id WHERE ip.person_id = ? ${_kidsClause(level, 'i.')} ORDER BY i.ord',
                [personId]))
              _item(db, row),
          ]);
      if (r case Ok(:final value)) out.addAll(value);
    }
    return Ok(out);
  }

  @override
  Future<Result<List<Place>>> places(String eventId) => _onEvent(eventId, (db) => [
        for (final r in db.select('SELECT * FROM places ORDER BY rowid'))
          Place(id: r['id'] as String, name: r['name'] as String, lat: r['lat'] as double?, lng: r['lng'] as double?,
              coordsApproximate: r['coords_status'] != 'verified'),
      ]);

  @override
  Future<Result<List<RouteStation>>> route(String eventId) => _onEvent(eventId, (db) => [
        for (final r in db.select('SELECT * FROM route_stations WHERE event_id = ? ORDER BY ord', [eventId]))
          RouteStation(order: r['ord'] as int, names: (jsonDecode(r['names'] as String) as List<Object?>).cast<String>(),
              lat: r['lat'] as double?, lng: r['lng'] as double?),
      ]);

  @override
  Future<Result<List<SourceRef>>> routeRefs(String eventId) => _onEvent(eventId, (db) => _refs(db, '$eventId.route'));

  @override
  Future<Result<List<Scene>>> scenes(String eventId) => _onEvent(eventId, (db) => [
        for (final s in db.select('SELECT * FROM scenes WHERE event_id = ? ORDER BY ord', [eventId]))
          Scene(
            id: s['id'] as String, order: s['ord'] as int, title: s['title'] as String,
            imageAsset: s['image_asset'] as String?, audioAsset: s['audio_asset'] as String?,
            art: s.containsKey('art') ? s['art'] as String? : null, // v1 packs have no art column
            texts: {
              for (final t in db.select('SELECT level, text FROM scene_texts WHERE scene_id = ?', [s['id']]))
                ReadingLevel.values.byName(t['level'] as String): t['text'] as String,
            },
          ),
      ]);

  Poem _poem(Database db, Row p) {
    final id = p['id'] as String;
    return Poem(
      id: id, eventId: p['event_id'] as String, title: p['title'] as String, audience: p['audience'] as String,
      note: p['note'] as String?, refs: _refs(db, id),
      verses: [
        for (final v in db.select('SELECT * FROM verses WHERE poem_id = ? ORDER BY ord', [id]))
          Verse(id: '$id.${v['ord']}', order: v['ord'] as int, sadr: v['sadr'] as String, ajuz: v['ajuz'] as String,
              aqwal: (v['aqwal'] as int) == 1, sharh: v['sharh'] as String?),
      ],
    );
  }

  @override
  Future<Result<List<Poem>>> poems(String eventId) =>
      _onEvent(eventId, (db) => [for (final p in db.select('SELECT * FROM poems WHERE event_id = ? ORDER BY rowid', [eventId])) _poem(db, p)]);

  @override
  Future<Result<Poem>> poem(String poemId) => _findOne(poemId, (db) {
        final rows = db.select('SELECT * FROM poems WHERE id = ?', [poemId]);
        return rows.isEmpty ? null : _poem(db, rows.first);
      });

  @override
  Future<Result<SourceInfo>> source(String sourceId) => _findOne(sourceId, (db) {
        final rows = db.select('SELECT * FROM sources WHERE id = ?', [sourceId]);
        if (rows.isEmpty) return null;
        final s = rows.first;
        return SourceInfo(id: sourceId, title: s['title'] as String, edition: s['edition'] as String?, editors: s['editors'] as String?);
      });

  static bool _has(Database db, String table) =>
      db.select("SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ?", [table]).isNotEmpty; // v1 packs lack v2 tables

  static List<String> _ids(Database db, String table, String key, String id) =>
      [for (final r in db.select('SELECT item_id FROM $table WHERE $key = ? ORDER BY rowid', [id])) r['item_id'] as String];

  @override
  Future<Result<List<Lesson>>> lessons(String eventId, {String audience = 'adult'}) => _onEvent(eventId, (db) => [
        if (_has(db, 'lessons'))
          for (final r in db.select('SELECT * FROM lessons WHERE event_id = ? AND audience = ? ORDER BY ord', [eventId, audience]))
            Lesson(id: r['id'] as String, audience: r['audience'] as String, order: r['ord'] as int, text: r['text'] as String,
                itemIds: _ids(db, 'lesson_items', 'lesson_id', r['id'] as String)),
      ]);

  @override
  Future<Result<List<QuizQuestion>>> quiz(String eventId) => _onEvent(eventId, (db) => [
        if (_has(db, 'quiz'))
          for (final r in db.select('SELECT * FROM quiz WHERE event_id = ? ORDER BY ord', [eventId]))
            QuizQuestion(id: r['id'] as String, order: r['ord'] as int, question: r['question'] as String,
                choices: [for (final c in jsonDecode(r['choices'] as String) as List) c as String], answer: r['answer'] as int,
                itemIds: _ids(db, 'quiz_items', 'quiz_id', r['id'] as String)),
      ]);

  @override
  Future<Result<List<Video>>> videos(String eventId, {String audience = 'adult'}) => _onEvent(eventId, (db) {
        final cols = {for (final r in db.select('PRAGMA table_info(lectures)')) r['name'] as String};
        if (!cols.contains('audience')) return <Video>[];
        return [
          for (final r in db.select('SELECT * FROM lectures WHERE event_id = ? AND audience = ? ORDER BY rowid', [eventId, audience]))
            Video(id: r['id'] as String, youtubeId: r['provider_id'] as String, title: r['title'] as String, channel: r['speaker'] as String,
                audience: r['audience'] as String, thumbnailUrl: r['thumbnail_url'] as String?, durationS: r['duration_s'] as int?, views: r['views'] as int?),
        ];
      });

  @override
  Future<Result<bool>> videosFetched(String eventId) =>
      _onEvent(eventId, (db) => db.select("SELECT value FROM meta WHERE key = 'videos_fetched'").firstOrNull?['value'] == 'true');

  @override
  Future<Result<List<ExternalLink>>> links(String eventId) => _onEvent(eventId, (db) => [
        if (_has(db, 'links'))
          for (final r in db.select('SELECT * FROM links WHERE event_id = ? ORDER BY rowid', [eventId]))
            if (Uri.tryParse(r['url'] as String) case final u? when u.scheme == 'https')
              ExternalLink(id: r['id'] as String, kind: r['kind'] as String, title: r['title'] as String, publisher: r['publisher'] as String,
                  url: u, summary: r['summary'] as String?, licence: r['licence'] as String?),
      ]);

  /// Result groups, in display order (docs/DATA_MODEL.md §5). BM25 within a group is DB-06.
  static const _kindOrder = ['item', 'person', 'place', 'verse'];

  static String _likeEscape(String t) => t.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_');

  @override
  Future<Result<List<SearchHit>>> search(String query, {int limit = 50, ReadingLevel level = ReadingLevel.adult}) async {
    final match = ftsMatch(query);
    final short = searchQueryTokens(query).where((t) => t.length < 3).toList();
    if (match.isEmpty && short.isEmpty) return const Ok(<SearchHit>[]);
    final kidsOnly = level != ReadingLevel.adult;
    // Short tokens are filtered in SQL over the whole index, never over a truncated sample.
    final where = [
      if (match.isNotEmpty) 'search MATCH ?',
      for (final _ in short) r"norm LIKE ? ESCAPE '\'",
      if (kidsOnly) "NOT (kind = 'item' AND target_id IN (SELECT id FROM items WHERE kids_allowed = 0))",
    ].join(' AND ');
    final args = [if (match.isNotEmpty) match, for (final t in short) '%${_likeEscape(t)}%'];
    final hits = <(int, int, SearchHit)>[]; // (kind rank, document order, hit)
    var packIndex = 0;
    for (final db in _packs.values) {
      final base = packIndex++ * 1000000;
      final r = _guard(() => [
            for (final row in db.select('SELECT rowid, kind, target_id FROM search WHERE $where ORDER BY rowid LIMIT ?', [...args, limit]))
              (
                _rank(row['kind'] as String),
                base + (row['rowid'] as int),
                SearchHit(
                  kind: row['kind'] as String,
                  targetId: row['target_id'] as String,
                  parentId: row['kind'] == 'verse' ? _poemOfVerse(db, row['target_id'] as String) : null,
                ),
              ),
          ]);
      if (r case Ok(:final value)) hits.addAll(value);
    }
    hits.sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
    return Ok([for (final h in hits.take(limit)) h.$3]);
  }

  static int _rank(String kind) {
    final i = _kindOrder.indexOf(kind);
    return i < 0 ? _kindOrder.length : i;
  }

  /// Resolves a verse id to its poem through the data, never by parsing the id.
  static String? _poemOfVerse(Database db, String verseId) {
    final r = db.select("SELECT poem_id FROM verses WHERE poem_id || '.' || ord = ?", [verseId]);
    return r.isEmpty ? null : r.first['poem_id'] as String;
  }
}
