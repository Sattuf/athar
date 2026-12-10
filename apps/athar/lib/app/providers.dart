import 'package:athar_content/athar_content.dart';
import 'package:athar_core/athar_core.dart';
import 'package:athar_user_data/athar_user_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'bootstrap.dart';
import 'user_data.dart';

/// Overridden in main() with the real services and in tests with fakes.
final servicesProvider = Provider<AppServices>((_) => throw UnimplementedError('override servicesProvider'));
final contentProvider = Provider<ContentRepository>((ref) => ref.watch(servicesProvider).content);
final userDataProvider = Provider<UserData>((ref) => ref.watch(servicesProvider).user);

/// A [Failure] carried through AsyncValue.error, so the UI can explain it in Arabic.
final class FailureException implements Exception {
  const FailureException(this.failure);
  final Failure failure;
  @override
  String toString() => failure.debugMessage;
}

Future<T> unwrap<T>(Future<Result<T>> f) async => switch (await f) {
      Ok(:final value) => value,
      Err(:final failure) => throw FailureException(failure),
    };

// ── settings ─────────────────────────────────────────────────────────────
final settingsProvider = StreamProvider<Map<String, Object?>>((ref) => ref.watch(userDataProvider).settings.watchAll());

final themeModeProvider = Provider<ThemeMode>((ref) {
  final v = ref.watch(settingsProvider).valueOrNull?[SettingKeys.theme];
  return switch (v) { 'light' => ThemeMode.light, 'dark' => ThemeMode.dark, _ => ThemeMode.system };
});

final textScaleProvider = Provider<double>((ref) {
  final v = ref.watch(settingsProvider).valueOrNull?[SettingKeys.textScale];
  return v is num ? v.toDouble().clamp(0.9, 1.4) : 1.0;
});

final reduceMotionProvider = Provider<bool>((ref) => ref.watch(settingsProvider).valueOrNull?[SettingKeys.reduceMotion] == true);

final readingSpeedProvider = Provider<double>((ref) {
  final v = ref.watch(settingsProvider).valueOrNull?[SettingKeys.readingSpeed];
  return v is num ? v.toDouble().clamp(0.75, 1.5) : 1.0;
});

// ── profiles ─────────────────────────────────────────────────────────────
final profilesProvider = FutureProvider<List<Profile>>((ref) {
  ref.watch(settingsProvider); // refresh when the active profile changes
  return ref.watch(userDataProvider).profiles.all();
});

final activeProfileProvider = FutureProvider<Profile?>((ref) async {
  final id = ref.watch(settingsProvider).valueOrNull?[SettingKeys.activeProfile];
  if (id is! String) return null;
  return ref.watch(userDataProvider).profiles.byId(id);
});

/// Makes a profile active (creating it when [create] is given).
Future<Profile> activateProfile(WidgetRef ref, {Profile? existing, String? name, ProfileLevel? create}) async {
  final user = ref.read(userDataProvider);
  final p = existing ?? await user.profiles.create(displayName: name ?? '', level: create ?? ProfileLevel.adult);
  await user.settings.write(SettingKeys.activeProfile, p.id);
  ref.invalidate(profilesProvider);
  ref.invalidate(activeProfileProvider);
  return p;
}

ReadingLevel readingLevelOf(Profile? p) => switch (p?.level) {
      ProfileLevel.young => ReadingLevel.young,
      ProfileLevel.kids => ReadingLevel.kids,
      ProfileLevel.teen => ReadingLevel.teen,
      _ => ReadingLevel.adult,
    };

final progressProvider = StreamProvider<List<ProgressEntry>>((ref) {
  final p = ref.watch(activeProfileProvider).valueOrNull;
  if (p == null) return Stream.value(const []);
  return ref.watch(userDataProvider).progress.watchProgress(p.id);
});

final bookmarksProvider = StreamProvider<List<String>>((ref) {
  final p = ref.watch(activeProfileProvider).valueOrNull;
  if (p == null) return Stream.value(const []);
  return ref.watch(userDataProvider).bookmarks.watchBookmarks(p.id);
});

// ── content ──────────────────────────────────────────────────────────────
final eventsProvider = FutureProvider<List<SiraEvent>>((ref) => unwrap(ref.watch(contentProvider).events()));

/// The event the reader is on: the one opened last (settings), else the first in the Sira's order.
/// Null when no pack is installed.
final currentEventProvider = FutureProvider<SiraEvent?>((ref) async {
  final list = await ref.watch(eventsProvider.future);
  if (list.isEmpty) return null;
  final id = ref.watch(settingsProvider).valueOrNull?[SettingKeys.currentEvent];
  return list.where((e) => e.id == id).firstOrNull ?? list.first;
});

/// Remembers the event the reader opened, so «تابع القراءة» and the map follow them.
Future<void> selectEvent(WidgetRef ref, String eventId) async {
  final settings = ref.read(settingsProvider).valueOrNull;
  if (settings?[SettingKeys.currentEvent] == eventId) return;
  await ref.read(userDataProvider).settings.write(SettingKeys.currentEvent, eventId);
}

/// Events that have a children's story (scenes). Kids' screens only ever show these.
final kidsEventsProvider = FutureProvider<List<SiraEvent>>((ref) async {
  final out = <SiraEvent>[];
  for (final e in await ref.watch(eventsProvider.future)) {
    if ((await ref.watch(scenesProvider(e.id).future)).isNotEmpty) out.add(e);
  }
  return out;
});

/// The kids' story: the one chosen on the kids' home, else the reader's current event when it has a story,
/// else the first story in the Sira's order.
final kidsEventProvider = FutureProvider<SiraEvent?>((ref) async {
  final kids = await ref.watch(kidsEventsProvider.future);
  final chosen = ref.watch(settingsProvider).valueOrNull?[SettingKeys.kidsEvent];
  final current = await ref.watch(currentEventProvider.future);
  return kids.where((e) => e.id == chosen).firstOrNull ?? kids.where((e) => e.id == current?.id).firstOrNull ?? kids.firstOrNull;
});

/// Remembers the story chosen on the kids' home.
Future<void> selectKidsEvent(WidgetRef ref, String eventId) => ref.read(userDataProvider).settings.write(SettingKeys.kidsEvent, eventId);

/// Events with a drawn route (stations), and the one the map shows.
final routeEventsProvider = FutureProvider<List<SiraEvent>>((ref) async {
  final out = <SiraEvent>[];
  for (final e in await ref.watch(eventsProvider.future)) {
    if ((await ref.watch(routeProvider(e.id).future)).isNotEmpty) out.add(e);
  }
  return out;
});
final mapEventProvider = FutureProvider<SiraEvent?>((ref) async {
  final withRoute = await ref.watch(routeEventsProvider.future);
  final current = await ref.watch(currentEventProvider.future);
  return withRoute.where((e) => e.id == current?.id).firstOrNull ?? withRoute.firstOrNull;
});

/// Everyone and every poem across all events, in the Sira's order, each person once.
final allPeopleProvider = FutureProvider<List<Person>>((ref) async {
  final seen = <String>{};
  return [
    for (final e in await ref.watch(eventsProvider.future))
      for (final p in await ref.watch(peopleProvider(e.id).future))
        if (seen.add(p.id)) p,
  ];
});
final allPoemsProvider = FutureProvider<List<(SiraEvent, Poem)>>((ref) async => [
      for (final e in await ref.watch(eventsProvider.future))
        for (final p in await ref.watch(poemsProvider(e.id).future)) (e, p),
    ]);

final itemsProvider = FutureProvider.family<List<NarrationItem>, (String, ReadingLevel)>(
    (ref, a) => unwrap(ref.watch(contentProvider).items(a.$1, level: a.$2)));
final peopleProvider = FutureProvider.family<List<Person>, String>((ref, e) => unwrap(ref.watch(contentProvider).people(e)));
final placesProvider = FutureProvider.family<List<Place>, String>((ref, e) => unwrap(ref.watch(contentProvider).places(e)));
final routeProvider = FutureProvider.family<List<RouteStation>, String>((ref, e) => unwrap(ref.watch(contentProvider).route(e)));
final routeRefsProvider = FutureProvider.family<List<SourceRef>, String>((ref, e) => unwrap(ref.watch(contentProvider).routeRefs(e)));
final scenesProvider = FutureProvider.family<List<Scene>, String>((ref, e) => unwrap(ref.watch(contentProvider).scenes(e)));
final poemsProvider = FutureProvider.family<List<Poem>, String>((ref, e) => unwrap(ref.watch(contentProvider).poems(e)));
final poemProvider = FutureProvider.family<Poem, String>((ref, id) => unwrap(ref.watch(contentProvider).poem(id)));
final personProvider = FutureProvider.family<Person, String>((ref, id) => unwrap(ref.watch(contentProvider).person(id)));
final personItemsProvider =
    FutureProvider.family<List<NarrationItem>, String>((ref, id) => unwrap(ref.watch(contentProvider).itemsForPerson(id)));
final sourceProvider = FutureProvider.family<SourceInfo, String>((ref, id) => unwrap(ref.watch(contentProvider).source(id)));

final lessonsProvider =
    FutureProvider.family<List<Lesson>, (String, String)>((ref, k) => unwrap(ref.watch(contentProvider).lessons(k.$1, audience: k.$2)));
final quizProvider = FutureProvider.family<List<QuizQuestion>, String>((ref, e) => unwrap(ref.watch(contentProvider).quiz(e)));
final videosProvider =
    FutureProvider.family<List<Video>, (String, String)>((ref, k) => unwrap(ref.watch(contentProvider).videos(k.$1, audience: k.$2)));
final videosFetchedProvider = FutureProvider.family<bool, String>((ref, e) => unwrap(ref.watch(contentProvider).videosFetched(e)));
final linksProvider = FutureProvider.family<List<ExternalLink>, String>((ref, e) => unwrap(ref.watch(contentProvider).links(e)));

/// Every asset bundled with the app. A picture is shown once its file sits at its fixed path (IMAGES_NEEDED.md),
/// with no code change; until then its place shows a plain placeholder. Never throws: no manifest = no pictures.
final bundledAssetsProvider = FutureProvider<Set<String>>((ref) async {
  try {
    return (await AssetManifest.loadFromAssetBundle(rootBundle)).listAssets().toSet();
  } on Object {
    return const <String>{};
  }
});
