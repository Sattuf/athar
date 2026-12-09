import 'package:athar_content/athar_content.dart';
import 'package:athar_design_system/athar_design_system.dart';
import 'package:athar_user_data/athar_user_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../shared/async_view.dart';
import '../../../shared/narration.dart';
import '../../../shared/scene_art.dart';

/// A-Event: scene header, date (hijri first), summary with ref, tabs:
/// details / people / places / narrations / lessons / sources. Each item: text + SourceRef + LayerBadge.
class EventScreen extends ConsumerStatefulWidget {
  const EventScreen({super.key, required this.eventId});
  final String eventId;

  @override
  ConsumerState<EventScreen> createState() => _EventScreenState();
}

class _EventScreenState extends ConsumerState<EventScreen> {
  int _tab = 0;
  int _section = 0;
  static const _tabs = ['التفاصيل', 'الأشخاص', 'الأماكن', 'الروايات', 'الدروس', 'المصادر'];

  @override
  void initState() {
    super.initState();
    // Opening an event makes it the one «تابع القراءة» returns to.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) selectEvent(ref, widget.eventId);
    });
  }

  /// Viewing a section in Details marks its items read (progress kind 'item').
  Future<void> _markRead(List<NarrationItem> items) async {
    final p = ref.read(activeProfileProvider).valueOrNull;
    if (p == null) return;
    final repo = ref.read(userDataProvider).progress;
    for (final i in items) {
      await repo.record(p.id, i.id, ProgressKind.item, completed: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final event = ref.watch(eventProviderFamily(widget.eventId));
    final saved = ref.watch(bookmarksProvider).valueOrNull?.contains(widget.eventId) ?? false;
    return Scaffold(
      appBar: AppBar(
        leading: const BackOrHome(),
        title: Text(event.valueOrNull?.title ?? ''),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: saved ? 'أزل من المحفوظات' : 'احفظ',
            icon: Icon(saved ? Icons.bookmark : Icons.bookmark_outline),
            onPressed: () async {
              final p = ref.read(activeProfileProvider).valueOrNull;
              if (p != null) await ref.read(userDataProvider).bookmarks.toggle(p.id, widget.eventId);
            },
          ),
        ],
      ),
      body: AsyncView(event, data: (e) {
        final items = ref.watch(itemsProvider((e.id, ReadingLevel.adult)));
        final first = ref.watch(scenesProvider(e.id)).valueOrNull?.firstOrNull;
        return ListView(children: [
          AspectRatio(
              aspectRatio: 2.2,
              child: EventBanner(title: e.title, art: first == null ? null : SceneArt.kindOf(first.art, 0), label: first?.title)),
          ReadingWidth(
            child: Padding(
              padding: const EdgeInsets.all(Space.s16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _Header(e),
                const SizedBox(height: Space.s16),
                _Tabs(tabs: _tabs, selected: _tab, onSelect: (i) => setState(() => _tab = i)),
                const SizedBox(height: Space.s8),
                AsyncView(items, data: (list) => switch (_tab) {
                      0 => _Details(event: e, items: list, section: _section, onSection: (s) => setState(() => _section = s), onShown: _markRead),
                      1 => _People(eventId: e.id),
                      2 => _Places(eventId: e.id),
                      3 => _Narrations(items: list),
                      4 => const Padding(
                          padding: EdgeInsets.symmetric(vertical: Space.s16),
                          child: CalmNotice(
                              title: 'الدروس',
                              body: 'تُكتب بعد مراجعة المراجع الشرعي، وتظهر هنا بعلامة «من صياغتنا» مفصولة عن نص المصدر.',
                              icon: Icons.lightbulb_outline)),
                      _ => _Sources(items: list, event: e),
                    }),
              ]),
            ),
          ),
        ]);
      }),
    );
  }
}

final eventProviderFamily = FutureProvider.family<SiraEvent, String>((ref, id) => unwrap(ref.watch(contentProvider).event(id)));

class _Header extends StatelessWidget {
  const _Header(this.e);
  final SiraEvent e;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).extension<AdultColors>()!;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
          child: Text.rich(TextSpan(children: [
            if (e.dateHijri != null) TextSpan(text: e.dateHijri, style: t.bodyMedium?.copyWith(color: c.textSecondary)),
            if (e.dateGregorian != null) TextSpan(text: '  ·  ${e.dateGregorian}', style: t.bodySmall), // gregorian smaller
          ])),
        ),
        Icon(Icons.check_circle_outline, size: Sizes.iconGrid * .7, color: c.actionPrimary),
        const SizedBox(width: Space.s4),
        Text('على الجهاز', style: t.bodySmall?.copyWith(color: c.actionPrimary)),
      ]),
      const SizedBox(height: Space.s12),
      Container(
        padding: const EdgeInsets.all(Space.s16),
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: BorderRadius.circular(Radii.adultMd * 1.5),
          border: Border.all(color: c.borderSubtle),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('في ثلاثة أسطر', style: t.labelLarge?.copyWith(color: c.textGold)),
          const SizedBox(height: Space.s8),
          SiraText(e.summary, trailing: [
            for (final r in e.summaryRefs)
              WidgetSpan(alignment: PlaceholderAlignment.middle, child: SourceRefMarker(vol: r.vol, page: r.page, onTap: () => showSourceSheet(context, r))),
          ]),
        ]),
      ),
    ]);
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.tabs, required this.selected, required this.onSelect});
  final List<String> tabs;
  final int selected;
  final ValueChanged<int> onSelect;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (var i = 0; i < tabs.length; i++)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: Space.s8),
              child: ChoiceChip(label: Text(tabs[i]), selected: i == selected, onSelected: (_) => onSelect(i), showCheckmark: false),
            ),
        ]),
      );
}

class _Details extends StatefulWidget {
  const _Details({required this.event, required this.items, required this.section, required this.onSection, required this.onShown});
  final SiraEvent event;
  final List<NarrationItem> items;
  final int section;
  final ValueChanged<int> onSection;
  final Future<void> Function(List<NarrationItem>) onShown;
  @override
  State<_Details> createState() => _DetailsState();
}

class _DetailsState extends State<_Details> {
  int? _marked;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final sections = widget.event.sections;
    if (sections.isEmpty) return const SizedBox.shrink();
    final idx = widget.section.clamp(0, sections.length - 1);
    final s = sections[idx];
    final list = widget.items.where((i) => i.sectionId == s.id).toList();
    if (_marked != idx && list.isNotEmpty) {
      _marked = idx;
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.onShown(list));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: Space.s8),
      Text('${idx + 1} من ${sections.length}', style: t.bodySmall),
      Semantics(header: true, child: Text(s.title, style: t.headlineSmall?.copyWith(fontSize: AdultType.heading))),
      if (list.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: Space.s16),
          child: CalmNotice(title: 'لا أخبار معتمدة في هذا القسم بعد', icon: Icons.hourglass_empty),
        ),
      for (final i in list) NarrationTile(i),
      const SizedBox(height: Space.s16),
      // Wrap, not Row: long section titles stack at 360 px instead of overflowing.
      Wrap(alignment: WrapAlignment.spaceBetween, spacing: Space.s8, runSpacing: Space.s8, children: [
        if (idx > 0) OutlinedButton(onPressed: () => widget.onSection(idx - 1), child: Text('السابق: ${sections[idx - 1].title}')),
        if (idx < sections.length - 1) FilledButton(onPressed: () => widget.onSection(idx + 1), child: Text('التالي: ${sections[idx + 1].title}')),
      ]),
    ]);
  }
}

class _People extends ConsumerWidget {
  const _People({required this.eventId});
  final String eventId;
  @override
  Widget build(BuildContext context, WidgetRef ref) => AsyncView(ref.watch(peopleProvider(eventId)), data: (people) {
        return Column(children: [
          for (final p in people)
            ListTile(
              leading: const Icon(Icons.badge_outlined),
              title: Text(p.name, style: const TextStyle(fontFamily: Fonts.adultDisplay, fontWeight: FontWeight.w700)),
              subtitle: p.honorific == null ? null : Text(p.honorific!),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => context.push('/adult/person/${p.id}'),
            ),
        ]);
      });
}

class _Places extends ConsumerWidget {
  const _Places({required this.eventId});
  final String eventId;
  @override
  Widget build(BuildContext context, WidgetRef ref) => AsyncView(ref.watch(placesProvider(eventId)), data: (places) {
        return Column(children: [
          for (final p in places)
            ListTile(
              leading: const Icon(Icons.place_outlined),
              title: Text(p.name),
              subtitle: Text(p.coordsApproximate ? 'الموضع تقريبي — قيد التحقيق' : 'الموضع محقَّق'),
              onTap: () => context.go('/adult/map'),
            ),
        ]);
      });
}

/// Narrations grouped by layer — a reading aid, never a grading of authenticity.
class _Narrations extends StatelessWidget {
  const _Narrations({required this.items});
  final List<NarrationItem> items;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: Space.s8),
      Text('طبقة الخبر كما في كتاب ابن هشام: من أي موضع جاء الخبر، لا حكم على صحته.', style: t.bodySmall),
      for (final layer in Layer.values)
        if (items.any((i) => i.layer == layer)) ...[
          const SizedBox(height: Space.s16),
          Row(children: [LayerBadge(layerOf(layer)), const SizedBox(width: Space.s8), Text('${items.where((i) => i.layer == layer).length}', style: t.bodySmall)]),
          for (final i in items.where((i) => i.layer == layer)) NarrationTile(i, showQuote: true),
        ],
    ]);
  }
}

class _Sources extends ConsumerWidget {
  const _Sources({required this.items, required this.event});
  final List<NarrationItem> items;
  final SiraEvent event;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final refs = <String, SourceRef>{};
    for (final r in [...event.summaryRefs, for (final i in items) ...i.refs]) {
      refs.putIfAbsent('${r.sourceId}:${r.vol}:${r.page}', () => r);
    }
    final sorted = refs.values.toList()..sort((a, b) => a.vol != b.vol ? a.vol.compareTo(b.vol) : a.page.compareTo(b.page));
    final source = sorted.isEmpty ? null : ref.watch(sourceProvider(sorted.first.sourceId)).valueOrNull;
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: Space.s8),
      if (source != null) ...[
        Text(source.title, style: t.titleMedium),
        if (source.editors != null) Text('تحقيق: ${source.editors}', style: t.bodySmall),
        const SizedBox(height: Space.s8),
      ],
      Text('${sorted.length} موضعًا في الكتاب', style: t.bodySmall),
      Wrap(spacing: Space.s4, children: [
        for (final r in sorted) SourceRefMarker(vol: r.vol, page: r.page, onTap: () => showSourceSheet(context, r)),
      ]),
    ]);
  }
}
