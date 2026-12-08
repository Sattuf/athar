import 'package:athar/app/bootstrap.dart';
import 'package:athar/app/user_data.dart';
import 'package:athar_content/athar_content.dart';
import 'package:athar_core/athar_core.dart';
import 'package:athar_user_data/athar_user_data.dart';
import 'package:drift/native.dart';

const _ref = SourceRef(sourceId: 'ibn_hisham', vol: 1, page: 480);

/// Small in-memory content set shaped like the Hijra pack (tests never read a real pack).
final class FakeContent implements ContentRepository {
  FakeContent({this.empty = false});
  final bool empty;

  static const kEvent = SiraEvent(
    id: 'hijra',
    title: 'الهجرة إلى المدينة',
    summary: 'خرج رسول الله ﷺ من مكة إلى المدينة.',
    summaryRefs: [_ref],
    dateHijri: 'ربيع الأول، 1 هـ',
    dateGregorian: '622م',
    sections: [Section(id: 'hijra.1', title: 'الإذن بالهجرة', order: 1), Section(id: 'hijra.2', title: 'الغار', order: 2)],
  );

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

  static const kPeople = [Person(id: 'abu_bakr', name: 'أبو بكر الصديق', honorific: 'رضي الله عنه'), Person(id: 'asma', name: 'أسماء بنت أبي بكر', honorific: 'رضي الله عنها')];
  static const kPlaces = [Place(id: 'thawr', name: 'غار ثور', lat: 21.37, lng: 39.85, coordsApproximate: true), Place(id: 'quba', name: 'قباء', coordsApproximate: true)];
  static final kRoute = [
    for (var i = 1; i <= 21; i++) RouteStation(order: i, names: i == 5 ? ['محطة $i', 'اسم آخر'] : ['محطة $i']),
  ];
  static final kScenes = [
    for (var i = 1; i <= 7; i++)
      Scene(id: 'hijra.scene.$i', order: i, title: 'المشهد $i', texts: {
        ReadingLevel.young: 'كلمات قليلة $i',
        ReadingLevel.kids: 'هذه قصة المشهد $i من رحلة الهجرة',
        ReadingLevel.teen: 'نص أطول قليلًا للمشهد $i من رحلة الهجرة المباركة',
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
  Future<Result<List<SiraEvent>>> events() async => _list([kEvent]);
  @override
  Future<Result<SiraEvent>> event(String eventId) async => eventId == 'hijra' && !empty ? _ok(FakeContent.kEvent) : Err(NotFound(eventId));
  @override
  Future<Result<List<NarrationItem>>> items(String eventId, {ReadingLevel level = ReadingLevel.adult}) async =>
      _list(level == ReadingLevel.adult ? items_ : items_.where((i) => i.kidsAllowed).toList());
  List<NarrationItem> get items_ => kItems;
  @override
  Future<Result<NarrationItem>> item(String itemId, {ReadingLevel level = ReadingLevel.adult}) async {
    final i = items_.where((i) => i.id == itemId).firstOrNull;
    return i == null ? Err(NotFound(itemId)) : _ok(i);
  }

  @override
  Future<Result<List<Person>>> people(String eventId) async => _list(FakeContent.kPeople);
  @override
  Future<Result<Person>> person(String personId) async {
    final p = FakeContent.kPeople.where((p) => p.id == personId).firstOrNull;
    return p == null ? Err(NotFound(personId)) : _ok(p);
  }

  @override
  Future<Result<List<NarrationItem>>> itemsForPerson(String personId, {ReadingLevel level = ReadingLevel.adult}) async =>
      _list(personId == 'abu_bakr' ? items_.take(2).toList() : const <NarrationItem>[]);
  @override
  Future<Result<List<Place>>> places(String eventId) async => _list(FakeContent.kPlaces);
  @override
  Future<Result<List<RouteStation>>> route(String eventId) async => _list(FakeContent.kRoute);
  @override
  Future<Result<List<SourceRef>>> routeRefs(String eventId) async => _list(const [_ref]);
  @override
  Future<Result<List<Scene>>> scenes(String eventId) async => _list(FakeContent.kScenes);
  @override
  Future<Result<List<Poem>>> poems(String eventId) async => _list(const [kPoem]);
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

  static TestServices create({bool emptyContent = false, bool drafts = true}) {
    final db = UserDatabase(NativeDatabase.memory());
    final repos = DriftUserRepositories(db);
    return TestServices._(db, repos,
        AppServices(content: FakeContent(empty: emptyContent), user: UserData.fromDrift(repos), draftContent: drafts, problems: const []));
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
