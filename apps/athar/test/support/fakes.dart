import 'package:athar/app/bootstrap.dart';
import 'package:athar/app/user_data.dart';
import 'package:athar_content/athar_content.dart';
import 'package:athar_core/athar_core.dart';
import 'package:athar_user_data/athar_user_data.dart';
import 'package:drift/native.dart';

const _ref = SourceRef(sourceId: 'ibn_hisham', vol: 1, page: 480);

/// Small in-memory content set: the Hijra (with story, route, poem) and an earlier event with none of those, so
/// the app's multi-event paths are exercised (tests never read a real pack).
final class FakeContent implements ContentRepository {
  FakeContent({this.empty = false, this.earlyStory = false});
  final bool empty;
  final bool earlyStory;

  static const kEvent = SiraEvent(
    id: 'hijra',
    title: 'الهجرة إلى المدينة',
    summary: 'خرج رسول الله ﷺ من مكة إلى المدينة.',
    summaryRefs: [_ref],
    dateHijri: 'ربيع الأول، 1 هـ',
    dateGregorian: '622م',
    sections: [Section(id: 'hijra.1', title: 'الإذن بالهجرة', order: 1), Section(id: 'hijra.2', title: 'الغار', order: 2)],
    sortKey: 140,
  );

  /// Earlier in the Sira, so it is first in the list; no story, no route, no poem.
  static const kEarly = SiraEvent(
    id: 'mawlid',
    title: 'المولد والرضاعة',
    summary: 'وُلد رسول الله ﷺ عام الفيل.',
    summaryRefs: [_ref],
    dateHijri: 'عام الفيل',
    sections: [Section(id: 'mawlid.1', title: 'المولد', order: 1)],
    sortKey: 10,
  );
  static final kEarlyItems = [
    NarrationItem(
        id: 'mawlid.1.1',
        eventId: 'mawlid',
        sectionId: 'mawlid.1',
        order: 1,
        text: 'وُلد رسول الله ﷺ يوم الاثنين.',
        quote: 'يوم الاثنين',
        layer: Layer.ishaq,
        kidsAllowed: true,
        refs: const [_ref]),
  ];
  static const kEarlyPeople = [Person(id: 'halima', name: 'حليمة السعدية', honorific: 'رضي الله عنها')];

  static final kItems = [
    for (var s = 1; s <= 2; s++)
      for (var i = 1; i <= 3; i++)
        NarrationItem(
          id: 'hijra.$s.$i',
          eventId: 'hijra',
          sectionId: 'hijra.$s',
          order: i,
          text: 'نص الرواية $s.$i عن ﴿ثَانِيَ اثْنَيْنِ إِذْ هُمَا فِي الْغَارِ﴾ [التوبة: 40].',
          quote: 'قال ابن إسحاق: ...',
          layer: Layer.values[(s + i) % Layer.values.length],
          kidsAllowed: i != 3,
          refs: const [_ref],
        ),
  ];

  static const kPeople = [
    Person(
        id: 'abu_bakr',
        name: 'أبو بكر الصديق',
        honorific: 'رضي الله عنه',
        lineage:
            Lineage(isNasab: true, quote: 'أبو بكر بن أبي قحافة، واسمه عتيق', layer: Layer.ishaq, ref: SourceRef(sourceId: 'ibn-hisham', vol: 1, page: 249))),
    Person(id: 'asma', name: 'أسماء بنت أبي بكر', honorific: 'رضي الله عنها')
  ];
  static const kPlaces = [
    Place(id: 'thawr', name: 'غار ثور', lat: 21.37, lng: 39.85, coordsApproximate: true),
    Place(id: 'quba', name: 'قباء', coordsApproximate: true)
  ];
  static final kRoute = [
    for (var i = 1; i <= 21; i++)
      RouteStation(
          order: i,
          names: i == 5 ? ['محطة $i', 'اسم آخر'] : ['محطة $i'],
          lat: i == 1 ? 21.4225 : (i == 21 ? 24.4392 : null),
          lng: i == 1 ? 39.8261 : (i == 21 ? 39.6172 : null)),
  ];
  static final kScenes = [
    for (var i = 1; i <= 7; i++)
      Scene(id: 'hijra.scene.$i', order: i, title: 'المشهد $i', texts: {
        ReadingLevel.young: 'كلمات قليلة $i',
        ReadingLevel.kids: 'هذه قصة المشهد $i من رحلة الهجرة',
        ReadingLevel.teen: 'نص أطول قليلًا للمشهد $i من رحلة الهجرة المباركة',
      }),
  ];

  /// With [FakeContent.earlyStory]: a children's story for the early event too — drawn places, no route.
  static final kEarlyScenes = [
    for (var i = 1; i <= 4; i++)
      Scene(id: 'mawlid.scene.$i', order: i, title: 'مشهد المولد $i', art: i.isEven ? 'tents' : 'kaaba', texts: {
        ReadingLevel.young: 'مولد $i',
        ReadingLevel.kids: 'قصة المولد $i',
        ReadingLevel.teen: 'قصة المولد بتفصيل $i',
      }),
  ];
  static const kPoem = Poem(
    id: 'umm_mabad',
    eventId: 'hijra',
    title: 'قصيدة الهاتف',
    audience: 'adult',
    note: 'قال ابن هشام: ...',
    verses: [
      Verse(id: 'poem.umm_mabad.1', order: 1, sadr: 'جزى الله ربُّ الناس خيرَ جزائه', ajuz: 'رفيقين حلّا خيمتَي أمّ معبدِ', aqwal: false),
      Verse(id: 'poem.umm_mabad.2', order: 2, sadr: 'هما نزلاها بالهدى واهتدت به', ajuz: 'فقد فاز من أمسى رفيقَ محمدِ', aqwal: true),
    ],
    refs: [_ref],
  );

  Result<T> _ok<T>(T v) => Ok(v);
  Result<List<T>> _list<T>(List<T> v) => Ok(empty ? <T>[] : v);

  @override
  Future<Result<List<SiraEvent>>> events() async => _list([kEarly, kEvent]);
  @override
  Future<Result<SiraEvent>> event(String eventId) async => switch (eventId) {
        _ when empty => Err(NotFound(eventId)),
        'hijra' => _ok(FakeContent.kEvent),
        'mawlid' => _ok(FakeContent.kEarly),
        _ => Err(NotFound(eventId)),
      };
  bool _hijra(String eventId) => eventId == 'hijra';
  @override
  Future<Result<List<NarrationItem>>> items(String eventId, {ReadingLevel level = ReadingLevel.adult}) async {
    final all = _hijra(eventId) ? items_ : kEarlyItems;
    return _list(level == ReadingLevel.adult ? all : all.where((i) => i.kidsAllowed).toList());
  }

  List<NarrationItem> get items_ => kItems;
  @override
  Future<Result<NarrationItem>> item(String itemId, {ReadingLevel level = ReadingLevel.adult}) async {
    final i = [...items_, ...kEarlyItems].where((i) => i.id == itemId).firstOrNull;
    return i == null ? Err(NotFound(itemId)) : _ok(i);
  }

  @override
  Future<Result<List<Person>>> people(String eventId) async => _list(_hijra(eventId) ? FakeContent.kPeople : kEarlyPeople);
  @override
  Future<Result<Person>> person(String personId) async {
    final p = [...FakeContent.kPeople, ...kEarlyPeople].where((p) => p.id == personId).firstOrNull;
    return p == null ? Err(NotFound(personId)) : _ok(p);
  }

  @override
  Future<Result<List<NarrationItem>>> itemsForPerson(String personId, {ReadingLevel level = ReadingLevel.adult}) async =>
      _list(personId == 'abu_bakr' ? items_.take(2).toList() : const <NarrationItem>[]);
  @override
  Future<Result<List<Place>>> places(String eventId) async => _list(_hijra(eventId) ? FakeContent.kPlaces : const <Place>[]);
  @override
  Future<Result<List<RouteStation>>> route(String eventId) async => _list(_hijra(eventId) ? FakeContent.kRoute : <RouteStation>[]);
  @override
  Future<Result<List<SourceRef>>> routeRefs(String eventId) async => _list(_hijra(eventId) ? const [_ref] : const <SourceRef>[]);
  static const kLessons = [
    Lesson(id: 'hijra.lesson.1', audience: 'adult', order: 1, text: 'أخذ بالأسباب ثم توكل على الله.', itemIds: ['hijra.1.1']),
    Lesson(id: 'hijra.lesson.2', audience: 'adult', order: 2, text: 'تعاون أهل البيت في العمل الكبير.', itemIds: ['hijra.2.1']),
  ];
  static const kMoral = Lesson(id: 'hijra.moral', audience: 'kids', order: 0, text: 'الصديق الوفي يعين صاحبه.', itemIds: ['hijra.1.1']);
  static const kQuiz = [
    QuizQuestion(id: 'hijra.q.1', order: 0, question: 'أين اختبأ الصاحبان؟', choices: ['في غار', 'في بيت', 'في سوق'], answer: 0, itemIds: ['hijra.2.1']),
    QuizQuestion(id: 'hijra.q.2', order: 1, question: 'كم ليلة أقاما؟', choices: ['ليلة', 'ثلاثًا', 'عشرًا'], answer: 1, itemIds: ['hijra.2.2']),
  ];
  static const kVideo = Video(id: 'hijra.yt.abc', youtubeId: 'abc', title: 'درس في الهجرة', channel: 'قناة', audience: 'adult', durationS: 1800);
  static final kLink = ExternalLink(
      id: 'hijra.link.wikipedia',
      kind: 'article',
      title: 'الهجرة النبوية',
      publisher: 'ويكيبيديا العربية',
      url: Uri.parse('https://ar.wikipedia.org/wiki/x'),
      summary: 'ملخص المقال.',
      licence: 'CC BY-SA 4.0');

  @override
  Future<Result<List<Lesson>>> lessons(String eventId, {String audience = 'adult'}) async =>
      _list(_hijra(eventId) ? (audience == 'kids' ? const [kMoral] : kLessons) : const <Lesson>[]);
  @override
  Future<Result<List<QuizQuestion>>> quiz(String eventId) async => _list(_hijra(eventId) ? kQuiz : const <QuizQuestion>[]);
  @override
  Future<Result<List<Video>>> videos(String eventId, {String audience = 'adult'}) async =>
      _list(_hijra(eventId) && audience == 'adult' ? const [kVideo] : const <Video>[]);
  @override
  Future<Result<bool>> videosFetched(String eventId) async => _ok(_hijra(eventId));
  @override
  Future<Result<List<ExternalLink>>> links(String eventId) async => _list(_hijra(eventId) ? [kLink] : const <ExternalLink>[]);
  @override
  Future<Result<List<Scene>>> scenes(String eventId) async => _list(_hijra(eventId) ? FakeContent.kScenes : (earlyStory ? kEarlyScenes : <Scene>[]));
  @override
  Future<Result<List<Poem>>> poems(String eventId) async => _list(_hijra(eventId) ? const [kPoem] : const <Poem>[]);
  @override
  Future<Result<Poem>> poem(String poemId) async => poemId == kPoem.id ? _ok(FakeContent.kPoem) : Err(NotFound(poemId));
  @override
  Future<Result<SourceInfo>> source(String sourceId) async =>
      _ok(const SourceInfo(id: 'ibn_hisham', title: 'السيرة النبوية لابن هشام', edition: 'ط. الحلبي، 1955', editors: 'السقا، الأبياري، شلبي'));
  @override
  Future<Result<List<SearchHit>>> search(String query, {int limit = 50, ReadingLevel level = ReadingLevel.adult}) async => _list(const [
        SearchHit(kind: 'item', targetId: 'hijra.1.1'),
        SearchHit(kind: 'person', targetId: 'abu_bakr'),
        SearchHit(kind: 'place', targetId: 'thawr'),
        SearchHit(kind: 'verse', targetId: 'poem.umm_mabad.1', parentId: 'umm_mabad'),
      ]);
}

/// Real Drift user DB in memory: the same code paths as the app, nothing on disk.
final class TestServices {
  TestServices._(this.db, this.repos, this.services);
  final UserDatabase db;
  final DriftUserRepositories repos;
  final AppServices services;

  static TestServices create({bool emptyContent = false, bool drafts = true, bool earlyStory = false}) {
    final db = UserDatabase(NativeDatabase.memory());
    final repos = DriftUserRepositories(db);
    return TestServices._(
        db,
        repos,
        AppServices(
            content: FakeContent(empty: emptyContent, earlyStory: earlyStory), user: UserData.fromDrift(repos), draftContent: drafts, problems: const []));
  }

  Future<Profile> activeChild(ProfileLevel level) async {
    final p = await repos.create(displayName: 'سلمى', level: level);
    await repos.write(SettingKeys.activeProfile, p.id);
    return p;
  }

  Future<Profile> activeAdult() async {
    final p = await repos.create(displayName: 'قارئ', level: ProfileLevel.adult);
    await repos.write(SettingKeys.activeProfile, p.id);
    return p;
  }

  Future<void> close() => db.close();
}
