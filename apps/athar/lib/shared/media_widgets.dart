import 'package:athar_content/athar_content.dart';
import 'package:athar_design_system/athar_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/providers.dart';
import 'async_view.dart';
import 'narration.dart';

/// Opens [url] outside the app (the YouTube embedded player page, an article). Adult and parents screens only:
/// kids' screens never open anything on the network (AGENTS.md rule 6).
Future<void> openExternal(BuildContext context, Uri url) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final ok = await launchUrl(url, mode: LaunchMode.externalApplication).catchError((Object _) => false);
  if (!ok) messenger?.showSnackBar(SnackBar(content: Text('تعذّر فتح الرابط: $url')));
}

String _duration(int? s) {
  if (s == null) return '';
  final h = s ~/ 3600, m = (s % 3600) ~/ 60;
  return h > 0 ? '$h س $m د' : '$m د';
}

/// Reviewed videos of one event for one audience. Shows why the list is empty: no key yet, or none approved.
class VideoList extends ConsumerWidget {
  const VideoList({super.key, required this.eventId, required this.audience});
  final String eventId;
  final String audience;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    return AsyncView(ref.watch(videosProvider((eventId, audience))), data: (videos) {
      if (videos.isEmpty) {
        final fetched = ref.watch(videosFetchedProvider(eventId)).valueOrNull ?? false;
        return CalmNotice(
          icon: Icons.smart_display_outlined,
          title: fetched ? 'لا فيديوهات معتمدة لهذا الحدث بعد' : 'الفيديوهات تحتاج مفتاح YouTube',
          body: fetched
              ? 'تظهر الفيديوهات هنا بعد أن يراجعها المراجع الشرعي ويعتمدها.'
              : 'تُجلب الفيديوهات بأداة tools/youtube_search.py، وتحتاج مفتاح YouTube Data API في المتغير YOUTUBE_API_KEY داخل ملف ‎.env، ثم يراجعها المراجع الشرعي قبل أن تظهر.',
        );
      }
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('تُشغَّل في مشغّل YouTube المضمّن، ولا يُنزَّل أي فيديو.', style: t.bodySmall),
        for (final v in videos)
          ListTile(
            contentPadding: EdgeInsets.zero,
            minTileHeight: Sizes.touchAdult,
            leading: const Icon(Icons.play_circle_outline),
            title: Text(v.title, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text([v.channel, _duration(v.durationS)].where((s) => s.isNotEmpty).join(' · ')),
            onTap: () => openExternal(context, v.embedUrl),
          ),
      ]);
    });
  }
}

/// Further reading outside the book, each marked as such, with its publisher and licence.
class ExternalLinks extends ConsumerWidget {
  const ExternalLinks({super.key, required this.eventId});
  final String eventId;

  static const _kind = {'article': 'مقال', 'map': 'خريطة', 'timeline': 'خط زمني', 'book': 'الكتاب على الشبكة'};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).extension<AdultColors>()!;
    return AsyncView(ref.watch(linksProvider(eventId)), data: (links) {
      if (links.isEmpty) {
        return const CalmNotice(icon: Icons.travel_explore, title: 'لا قراءات خارجية معتمدة بعد', body: 'تظهر هنا بعد مراجعتها.');
      }
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('من خارج كتاب ابن هشام: للاستزادة، وليست مصدر الروايات في التطبيق.', style: t.bodySmall),
        for (final l in links)
          Card(
            color: c.bgSurface,
            margin: const EdgeInsets.only(top: Space.s12),
            child: InkWell(
              onTap: () => openExternal(context, l.url),
              child: Padding(
                padding: const EdgeInsets.all(Space.s16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${_kind[l.kind] ?? l.kind} · ${l.publisher}', style: t.labelMedium?.copyWith(color: c.textGold)),
                  const SizedBox(height: Space.s4),
                  Text(l.title, style: t.titleMedium),
                  if (l.summary != null) ...[
                    const SizedBox(height: Space.s8),
                    Text(l.summary!, style: t.bodyMedium, maxLines: 6, overflow: TextOverflow.ellipsis),
                  ],
                  if (l.licence != null) ...[
                    const SizedBox(height: Space.s4),
                    Text('الترخيص: ${l.licence}', style: t.bodySmall),
                  ],
                ]),
              ),
            ),
          ),
      ]);
    });
  }
}

/// «الدروس المستفادة»: our wording, set apart from the source text, each with the narrations it is drawn from.
class LessonsView extends ConsumerWidget {
  const LessonsView({super.key, required this.eventId, required this.items});
  final String eventId;
  final List<NarrationItem> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).extension<AdultColors>()!;
    final byId = {for (final i in items) i.id: i};
    return AsyncView(ref.watch(lessonsProvider((eventId, 'adult'))), data: (lessons) {
      if (lessons.isEmpty) {
        return const CalmNotice(icon: Icons.lightbulb_outline, title: 'الدروس قيد المراجعة', body: 'تظهر بعد أن يعتمدها المراجع الشرعي.');
      }
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('من صياغتنا، مستفادة من الروايات المذكورة تحت كل درس — ليست من نص الكتاب.', style: t.bodySmall),
        for (final l in lessons)
          Container(
            margin: const EdgeInsets.only(top: Space.s12),
            padding: const EdgeInsets.all(Space.s16),
            decoration: BoxDecoration(
              color: c.bgSurface,
              borderRadius: BorderRadius.circular(Radii.adultMd),
              border: BorderDirectional(start: BorderSide(color: c.decorGold, width: 3)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.text, style: t.bodyLarge),
              const SizedBox(height: Space.s8),
              Wrap(spacing: Space.s4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text('مستفاد من:', style: t.bodySmall),
                for (final r in {for (final id in l.itemIds) for (final r in byId[id]?.refs ?? const <SourceRef>[]) '${r.vol}:${r.page}': r}.values)
                  SourceRefMarker(vol: r.vol, page: r.page, onTap: () => showSourceSheet(context, r)),
              ]),
            ]),
          ),
      ]);
    });
  }
}
