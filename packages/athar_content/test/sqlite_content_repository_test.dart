import 'dart:io';

import 'package:athar_content/athar_content.dart';
import 'package:athar_core/athar_core.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

/// A small pack built from the real schema. Its pack id ('pack-a') deliberately differs from its event id ('e1').
Database fixturePack({int fillerRows = 0}) {
  final db = sqlite3.openInMemory();
  db.execute(File('../../content/db/content_schema.sql').readAsStringSync());
  db.execute('''
    INSERT INTO sources VALUES ('ibn-hisham', 'السيرة', NULL, NULL, NULL);
    INSERT INTO events VALUES ('e1', 'حدث', 'ملخص', NULL, NULL, NULL, 0, 'approved');
    INSERT INTO sections VALUES ('e1.1', 'e1', 'قسم', 0);
    INSERT INTO items VALUES ('e1.1.1', 'e1', 'e1.1', 0, 'خرج إلى الغار', 'ق', 'ishaq', 1, 'approved');
    INSERT INTO items VALUES ('e1.1.2', 'e1', 'e1.1', 1, 'في الغار سر', 'ق', 'ishaq', 0, 'approved');
    INSERT INTO route_stations(event_id, ord, names) VALUES ('e1', 1, 'not json');
    INSERT INTO poems VALUES ('poem.p', 'e1', 'قصيدة', 'adult', NULL, 'approved');
    INSERT INTO verses VALUES ('poem.p', 1, 'صدر الغار', 'عجز', 0, NULL);
  ''');
  final ins = db.prepare('INSERT INTO search VALUES (?, ?, ?)');
  for (var i = 0; i < fillerRows; i++) {
    ins.execute(['نص طويل بلا شيء', 'person', 'person.filler$i']);
  }
  ins
    ..execute(['خرج الي الغار', 'item', 'e1.1.1'])
    ..execute(['في الغار سر', 'item', 'e1.1.2'])
    ..execute(['ab', 'place', 'place.ab'])
    ..execute(['صدر الغار عجز', 'verse', 'poem.p.1'])
    ..close();
  return db;
}

List<SearchHit> ok(Result<List<SearchHit>> r) => switch (r) {
      Ok(:final value) => value,
      Err(:final failure) => fail('expected Ok, got ${failure.debugMessage}'),
    };

void main() {
  test('events are found through the pack\'s own events table, not the pack id', () async {
    final repo = SqliteContentRepository({'pack-a': fixturePack()});
    final events = switch (await repo.events()) { Ok(:final value) => value, Err() => fail('events failed') };
    expect(events.map((e) => e.id), ['e1']);
    expect(await repo.event('e1'), isA<Ok<SiraEvent>>());
    expect(switch (await repo.event('pack-a')) { Err(:final failure) => failure, Ok() => null }, isA<PackMissing>());
  });

  test('a malformed row becomes PackCorrupt instead of throwing', () async {
    final repo = SqliteContentRepository({'pack-a': fixturePack()});
    final r = await repo.route('e1'); // names = 'not json' → FormatException inside the guard
    expect(switch (r) { Err(:final failure) => failure, Ok() => null }, isA<PackCorrupt>());
  });

  test('an unreadable pack is reported, not thrown', () {
    final repo = SqliteContentRepository({'empty': sqlite3.openInMemory(), 'pack-a': fixturePack()});
    expect(repo.brokenPacks.keys, ['empty']);
  });

  test('kids never see items with kids_allowed = 0 in search', () async {
    final repo = SqliteContentRepository({'pack-a': fixturePack()});
    final adult = ok(await repo.search('الغار')).map((h) => h.targetId);
    final kids = ok(await repo.search('الغار', level: ReadingLevel.kids)).map((h) => h.targetId);
    expect(adult, containsAll(['e1.1.1', 'e1.1.2']));
    expect(kids, contains('e1.1.1'));
    expect(kids, isNot(contains('e1.1.2')));
  });

  test('a short-token query searches the whole index, not a sample', () async {
    final repo = SqliteContentRepository({'pack-a': fixturePack(fillerRows: 500)});
    expect(ok(await repo.search('في', limit: 5)).map((h) => h.targetId), ['e1.1.2']);
  });

  test('LIKE wildcards in a short token are literal', () async {
    final repo = SqliteContentRepository({'pack-a': fixturePack()});
    expect(ok(await repo.search('a_')), isEmpty); // '_' must not match the 'b' in 'ab'
  });

  test('verse hits carry their poem and results are grouped by kind', () async {
    final repo = SqliteContentRepository({'pack-a': fixturePack()});
    final hits = ok(await repo.search('الغار'));
    expect(hits.map((h) => h.kind), ['item', 'item', 'verse']);
    expect(hits.last.targetId, 'poem.p.1');
    expect(hits.last.parentId, 'poem.p');
  });

  test('scenes carry their drawn place (v2), and a v1 pack without the art column still reads', () async {
    final v2 = fixturePack()..execute("INSERT INTO scenes VALUES ('e1.scene.1', 'e1', 0, 'الغار', NULL, NULL, NULL, 'cave')");
    final v1 = fixturePack()
      ..execute('ALTER TABLE scenes DROP COLUMN art')
      ..execute("INSERT INTO scenes VALUES ('e1.scene.1', 'e1', 0, 'الغار', NULL, NULL, NULL)");
    for (final (db, art) in [(v2, 'cave'), (v1, null)]) {
      final scenes = switch (await SqliteContentRepository({'p': db}).scenes('e1')) { Ok(:final value) => value, Err() => fail('scenes failed') };
      expect(scenes.single.art, art);
    }
  });

  test('lessons, the quiz, videos and external links read from a v2 pack; a v1 pack gives empty lists', () async {
    final v2 = fixturePack()
      ..execute('''
        INSERT INTO meta VALUES ('videos_fetched', 'true');
        INSERT INTO lessons VALUES ('e1.moral', 'e1', 'kids', 0, 'درس للصغار', 'approved');
        INSERT INTO lessons VALUES ('e1.lesson.1', 'e1', 'adult', 1, 'درس للكبار', 'approved');
        INSERT INTO lesson_items VALUES ('e1.lesson.1', 'e1.1.1');
        INSERT INTO quiz VALUES ('e1.q.1', 'e1', 0, 'سؤال؟', '["أ","ب","ج"]', 2, 'approved');
        INSERT INTO quiz_items VALUES ('e1.q.1', 'e1.1.1');
        INSERT INTO lectures VALUES ('e1.yt.abc', 'e1', 'محاضرة', 'قناة', 'youtube', 'abc', 600, NULL, 'approved', 'adult', 'https://i.ytimg.com/x.jpg', 5000);
        INSERT INTO lectures VALUES ('e1.yt.kid', 'e1', 'قصة', 'قناة', 'youtube', 'kid', 300, NULL, 'approved', 'kids', NULL, 900);
        INSERT INTO links VALUES ('e1.link.w', 'e1', 'article', 'مقال', 'ويكيبيديا العربية', 'https://ar.wikipedia.org/wiki/x', 'ملخص', 'CC BY-SA 4.0', NULL, 'approved');
        INSERT INTO links VALUES ('e1.link.bad', 'e1', 'article', 'غير آمن', 'x', 'http://example.com', NULL, NULL, NULL, 'approved');
      ''');
    final repo = SqliteContentRepository({'p': v2});
    T value<T>(Result<T> r) => switch (r) { Ok(:final value) => value, Err(:final failure) => fail(failure.debugMessage) };
    expect(value(await repo.lessons('e1')).single.itemIds, ['e1.1.1']);
    expect(value(await repo.lessons('e1', audience: 'kids')).single.text, 'درس للصغار');
    final q = value(await repo.quiz('e1')).single;
    expect(q.choices, ['أ', 'ب', 'ج']);
    expect(q.answer, 2);
    expect(value(await repo.videos('e1')).single.embedUrl.toString(), 'https://www.youtube-nocookie.com/embed/abc');
    expect(value(await repo.videos('e1', audience: 'kids')).single.youtubeId, 'kid');
    expect(value(await repo.videosFetched('e1')), isTrue);
    expect(value(await repo.links('e1')).map((l) => l.id), ['e1.link.w'], reason: 'only https links reach users');

    final v1 = fixturePack()..execute('DROP TABLE lessons; DROP TABLE quiz; DROP TABLE links; ALTER TABLE lectures DROP COLUMN audience;');
    final old = SqliteContentRepository({'p': v1});
    expect(value(await old.lessons('e1')), isEmpty);
    expect(value(await old.quiz('e1')), isEmpty);
    expect(value(await old.videos('e1')), isEmpty);
    expect(value(await old.links('e1')), isEmpty);
    expect(value(await old.videosFetched('e1')), isFalse);
  });

  test('a person carries the lineage quoted from its page; packs without the table give none', () async {
    final db = fixturePack()
      ..execute('''
        INSERT INTO people VALUES ('person.x', 'فلان', 'رضي الله عنه', NULL);
        INSERT INTO person_lineage VALUES ('person.x', 'nasab', 'فلان بن فلان', 'ishaq', 'ibn-hisham', 1, 249, NULL);
        INSERT INTO people VALUES ('person.y', 'علان', NULL, NULL);
      ''');
    final repo = SqliteContentRepository({'p': db});
    T value<T>(Result<T> r) => switch (r) { Ok(:final value) => value, Err(:final failure) => fail(failure.debugMessage) };
    final x = value(await repo.person('person.x')).lineage!;
    expect(x.isNasab, isTrue);
    expect(x.quote, 'فلان بن فلان');
    expect(x.layer, Layer.ishaq);
    expect((x.ref.vol, x.ref.page), (1, 249));
    expect(value(await repo.person('person.y')).lineage, isNull);
    final old = fixturePack()..execute('DROP TABLE person_lineage; INSERT INTO people VALUES (\'person.x\', \'فلان\', NULL, NULL);');
    expect(value(await SqliteContentRepository({'p': old}).person('person.x')).lineage, isNull);
  });
}
