import 'package:athar_user_data/athar_user_data.dart';
import 'package:drift/native.dart';
import 'package:test/test.dart';

void main() {
  late UserDatabase db;
  late DriftUserRepositories repo;
  var now = 1000;

  setUp(() {
    db = UserDatabase(NativeDatabase.memory());
    var n = 0;
    repo = DriftUserRepositories(db, clock: () => now, newId: () => 'id-${n++}');
  });
  tearDown(() => db.close());

  test('profiles: create, list, level change, archive', () async {
    final a = await repo.create(displayName: '  ', level: ProfileLevel.adult);
    final k = await repo.create(displayName: 'سلمى', level: ProfileLevel.kids);
    expect(a.displayName, 'قارئ'); // blank names get a default
    expect((await repo.all()).map((p) => p.id), [a.id, k.id]);
    await repo.setLevel(k.id, ProfileLevel.teen);
    expect((await repo.byId(k.id))!.level, ProfileLevel.teen);
    await repo.archive(a.id);
    expect((await repo.all()).map((p) => p.id), [k.id]);
  });

  test('progress never goes backwards', () async {
    final k = await repo.create(displayName: 'x', level: ProfileLevel.kids);
    await repo.record(k.id, 'hijra.scene.1', ProgressKind.scene, completed: true, stars: 3);
    await repo.record(k.id, 'hijra.scene.1', ProgressKind.scene, stars: 1);
    final e = (await repo.forProfile(k.id)).single;
    expect(e.completed, isTrue);
    expect(e.stars, 3);
  });

  test('deleting a profile cascades to its rows (foreign keys on)', () async {
    final k = await repo.create(displayName: 'x', level: ProfileLevel.kids);
    await repo.record(k.id, 'hijra.scene.1', ProgressKind.scene, completed: true);
    await repo.toggle(k.id, 'hijra');
    await db.customStatement("DELETE FROM profiles WHERE id = '${k.id}'");
    expect(await repo.forProfile(k.id), isEmpty);
    expect(await repo.watchBookmarks(k.id).first, isEmpty);
  });

  test('bookmarks toggle', () async {
    final a = await repo.create(displayName: 'a', level: ProfileLevel.adult);
    expect(await repo.toggle(a.id, 'hijra'), isTrue);
    expect(await repo.watchBookmarks(a.id).first, ['hijra']);
    expect(await repo.toggle(a.id, 'hijra'), isFalse);
    expect(await repo.watchBookmarks(a.id).first, isEmpty);
  });

  test('sessions: totals and counts since a time', () async {
    final k = await repo.create(displayName: 'x', level: ProfileLevel.kids);
    await repo.add(k.id, 'story:1', startedAt: 100, durationMs: 60000);
    await repo.add(k.id, 'game:order', startedAt: 5000, durationMs: 120000);
    await repo.add(k.id, 'game:walk', startedAt: 6000, durationMs: -5); // clamped to 0
    expect(await repo.totalSince(k.id, 0), const Duration(minutes: 3));
    expect(await repo.totalSince(k.id, 1000), const Duration(minutes: 2));
    expect(await repo.countSince(k.id, 'game:', 0), 2);
  });

  test('settings: JSON round trip and typed read', () async {
    await repo.write(SettingKeys.textScale, 1.2);
    await repo.write(SettingKeys.theme, 'dark');
    expect(await repo.read<double>(SettingKeys.textScale), 1.2);
    expect(await repo.read<String>(SettingKeys.theme), 'dark');
    expect(await repo.read<int>(SettingKeys.theme), isNull); // wrong type → null, never a throw
    expect((await repo.watchAll().first)[SettingKeys.theme], 'dark');
  });

  test('installed packs: only verified rows, upsert by pack id', () async {
    now = 7;
    const info = InstalledPackInfo(packId: 'hijra', version: '1.0.0', schemaVersion: 1, fileName: 'hijra/hijra-1.0.0.db', sha256: 'ab', bytes: 10, installedAt: 7);
    await repo.saveInstalled(info);
    await repo.saveInstalled(const InstalledPackInfo(
        packId: 'hijra', version: '1.1.0', schemaVersion: 1, fileName: 'hijra/hijra-1.1.0.db', sha256: 'cd', bytes: 11, installedAt: 8));
    expect((await repo.installed('hijra'))!.version, '1.1.0');
    expect(await repo.allInstalled(), hasLength(1));
  });
}
