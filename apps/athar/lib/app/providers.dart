import 'package:athar_content/athar_content.dart';
import 'package:athar_core/athar_core.dart';
import 'package:athar_user_data/athar_user_data.dart';
import 'package:flutter/material.dart';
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

/// Phase 1 has one event. Null when no approved pack is installed.
final currentEventProvider = FutureProvider<SiraEvent?>((ref) async {
  final list = await ref.watch(eventsProvider.future);
  return list.isEmpty ? null : list.first;
});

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
