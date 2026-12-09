import 'package:athar_content/athar_content.dart';
import 'package:athar_design_system/athar_design_system.dart';
import 'package:athar_user_data/athar_user_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../shared/async_view.dart';
import '../../../shared/scene_art.dart';

/// Sections fully read = every adult item of the section marked completed.
final sectionsReadProvider = FutureProvider.family<(int, int, String?), String>((ref, eventId) async {
  final event = await unwrap(ref.watch(contentProvider).event(eventId));
  final items = await ref.watch(itemsProvider((eventId, ReadingLevel.adult)).future);
  final done = {for (final p in ref.watch(progressProvider).valueOrNull ?? const <ProgressEntry>[]) if (p.completed) p.contentId};
  var read = 0;
  String? next;
  for (final s in event.sections) {
    final ids = items.where((i) => i.sectionId == s.id).map((i) => i.id);
    if (ids.isNotEmpty && ids.every(done.contains)) {
      read++;
    } else {
      next ??= s.title;
    }
  }
  return (read, event.sections.length, next);
});

/// '12 ربيع الأول 1 هـ' → '1 هـ' (the year, for compact cards).
String? hijriYear(String? h) {
  if (h == null) return null;
  final parts = h.split(' ');
  return parts.length <= 2 ? h : parts.sublist(parts.length - 2).join(' ');
}

/// A-Home: continue-reading card for the current event; explore tiles; every event of the Sira in order.
class AdultHomeScreen extends ConsumerWidget {
  const AdultHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    return SafeArea(
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.s16, Space.s8, Space.s16, Space.s8),
          child: Row(children: [
            Semantics(header: true, child: Text('أثَر', style: t.headlineSmall?.copyWith(fontSize: AdultType.title * 1.3))),
            const Spacer(),
            IconButton.outlined(tooltip: 'ابحث', onPressed: () => context.push('/adult/search'), icon: const Icon(Icons.search)),
          ]),
        ),
        const Divider(height: 1),
        Expanded(
          child: AsyncView(ref.watch(currentEventProvider), data: (event) {
            if (event == null) return const NoContentNotice();
            return ListView(padding: const EdgeInsets.all(Space.s16), children: [ReadingWidth(child: _HomeBody(event))]);
          }),
        ),
      ]),
    );
  }
}

class _HomeBody extends ConsumerWidget {
  const _HomeBody(this.event);
  final SiraEvent event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).extension<AdultColors>()!;
    final read = ref.watch(sectionsReadProvider(event.id)).valueOrNull;
    final events = ref.watch(eventsProvider).valueOrNull ?? const <SiraEvent>[];
    final people = ref.watch(allPeopleProvider).valueOrNull?.length;
    final poems = ref.watch(allPoemsProvider).valueOrNull?.length;
    final mapEvent = ref.watch(mapEventProvider).valueOrNull;
    final first = ref.watch(scenesProvider(event.id)).valueOrNull?.firstOrNull;
    final date = [hijriYear(event.dateHijri), event.dateGregorian].whereType<String>().where((s) => s.isNotEmpty).join(' · '); // hijri first
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Card(
        color: c.bgSurface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.adultMd * 1.5), side: BorderSide(color: c.borderSubtle)),
        child: InkWell(
          onTap: () => context.push('/adult/event/${event.id}'),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            AspectRatio(aspectRatio: 2.3, child: EventBanner(title: event.title, art: first == null ? null : SceneArt.kindOf(first.art, 0), label: first?.title)),
            Padding(
              padding: const EdgeInsets.all(Space.s16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [Text('تابع القراءة', style: t.bodySmall), const Spacer(), Text(date, style: t.bodySmall)]),
                const SizedBox(height: Space.s8),
                Text(event.title, style: t.headlineSmall),
                const SizedBox(height: Space.s12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(Radii.pill),
                  child: LinearProgressIndicator(
                    value: read == null || read.$2 == 0 ? 0 : read.$1 / read.$2,
                    minHeight: Space.s8,
                    backgroundColor: c.bgSunken,
                    color: c.actionPrimary,
                    semanticsLabel: 'تقدم القراءة',
                  ),
                ),
                const SizedBox(height: Space.s8),
                Text(read == null ? '' : 'قرأت ${read.$1} من ${read.$2} أقسام${read.$3 == null ? '' : ' · ${read.$3}'}', style: t.bodySmall),
              ]),
            ),
          ]),
        ),
      ),
      const SizedBox(height: Space.s24),
      Text('استكشف السيرة', style: t.headlineSmall?.copyWith(fontSize: AdultType.heading)),
      const SizedBox(height: Space.s12),
      LayoutBuilder(builder: (context, box) {
        final cols = box.maxWidth >= 600 ? 4 : 2;
        final tiles = [
          _Tile('الخط الزمني', '${events.length} حدثًا بترتيب السيرة', Icons.timeline, c.actionPrimary, '/adult/timeline'),
          if (mapEvent != null) _Tile('المسار', mapEvent.title, Icons.map_outlined, c.actionPrimary, '/adult/map'),
          _Tile('الأشخاص', people == null ? '' : '$people شخصًا', Icons.badge_outlined, c.actionPrimary, '/adult/people'),
          _Tile('الشعر', poems == null ? '' : '$poems قصائد وأبيات', Icons.format_align_justify, c.layerPoetry, '/adult/poems'),
        ];
        return Wrap(spacing: Space.s12, runSpacing: Space.s12, children: [
          for (final tile in tiles) SizedBox(width: (box.maxWidth - Space.s12 * (cols - 1)) / cols, child: tile),
        ]);
      }),
      const SizedBox(height: Space.s24),
      Semantics(header: true, child: Text('أحداث السيرة', style: t.headlineSmall?.copyWith(fontSize: AdultType.heading))),
      const SizedBox(height: Space.s8),
      for (final e in events)
        Card(
          color: e.id == event.id ? c.bgSunken : c.bgSurface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.adultMd), side: BorderSide(color: c.borderSubtle)),
          child: ListTile(
            title: Text(e.title, style: t.titleMedium),
            subtitle: e.dateHijri == null ? null : Text(e.dateHijri!, style: t.bodySmall),
            trailing: const Icon(Icons.chevron_left),
            onTap: () {
              selectEvent(ref, e.id);
              context.push('/adult/event/${e.id}');
            },
          ),
        ),
    ]);
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.title, this.subtitle, this.icon, this.color, this.route);
  final String title, subtitle, route;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).extension<AdultColors>()!;
    return Card(
      color: c.bgSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.adultMd * 1.5), side: BorderSide(color: c.borderSubtle)),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.adultMd * 1.5),
        onTap: () => context.push(route),
        child: Padding(
          padding: const EdgeInsets.all(Space.s16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: color),
            const SizedBox(height: Space.s12),
            Text(title, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: Space.s4),
            Text(subtitle, style: t.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
          ]),
        ),
      ),
    );
  }
}
