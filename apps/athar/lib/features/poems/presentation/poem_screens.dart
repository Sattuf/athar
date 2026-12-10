import 'package:athar_content/athar_content.dart';
import 'package:athar_design_system/athar_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../shared/async_view.dart';
import '../../../shared/narration.dart';

class PoemsScreen extends ConsumerWidget {
  const PoemsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(leading: const BackOrHome(), title: const Text('الشعر')),
        body: AsyncView(ref.watch(eventsProvider), data: (events) {
          if (events.isEmpty) return const NoContentNotice();
          return AsyncView(ref.watch(allPoemsProvider), data: (poems) {
            if (poems.isEmpty) {
              return const Padding(padding: EdgeInsets.all(Space.s16), child: CalmNotice(title: 'لا أبيات معتمدة بعد', icon: Icons.hourglass_empty));
            }
            return ListView(padding: const EdgeInsets.all(Space.s16), children: [
              ReadingWidth(
                child: Column(children: [
                  for (final (e, p) in poems)
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.format_align_justify),
                        title: Text(p.title),
                        subtitle: Text('${e.title} · ${p.verses.length} أبيات'),
                        trailing: const Icon(Icons.chevron_left),
                        onTap: () => context.push('/adult/poem/${p.id}'),
                      ),
                    ),
                ]),
              ),
            ]);
          });
        }),
      );
}

/// A-Poem: verses as two hemistichs (stacked under 400 px), aqwal badge per verse, sharh after review, Ibn Hishām's note.
class PoemScreen extends ConsumerWidget {
  const PoemScreen({super.key, required this.poemId, this.highlightVerse});
  final String poemId;
  final String? highlightVerse;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).extension<AdultColors>()!;
    return Scaffold(
      appBar: AppBar(leading: const BackOrHome()),
      body: AsyncView(ref.watch(poemProvider(poemId)), data: (Poem p) {
        final stack = MediaQuery.sizeOf(context).width < 400;
        final verseStyle = t.bodyLarge?.copyWith(fontFamily: Fonts.adultDisplay, height: LineHeights.poetry, fontSize: AdultType.bodyLg + 2);
        return ListView(padding: const EdgeInsets.all(Space.s16), children: [
          ReadingWidth(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(p.title, style: t.headlineSmall),
              const SizedBox(height: Space.s8),
              Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: Space.s8, children: [
                const LayerBadge(NarrationLayer.poetry),
                for (final r in p.refs) SourceRefMarker(vol: r.vol, page: r.page, onTap: () => showSourceSheet(context, r)),
              ]),
              const SizedBox(height: Space.s16),
              for (final v in p.verses)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: Space.s12),
                  decoration: BoxDecoration(
                    color: v.id == highlightVerse ? c.bgSunken : null,
                    border: Border(bottom: BorderSide(color: c.borderSubtle)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    if (stack) ...[
                      Text(v.sadr, style: verseStyle),
                      Padding(padding: const EdgeInsetsDirectional.only(start: Space.s32), child: Text(v.ajuz, style: verseStyle)),
                    ] else
                      Row(children: [
                        Expanded(child: Text(v.sadr, style: verseStyle, textAlign: TextAlign.center)),
                        const SizedBox(width: Space.s24),
                        Expanded(child: Text(v.ajuz, style: verseStyle, textAlign: TextAlign.center)),
                      ]),
                    const SizedBox(height: Space.s4),
                    Row(children: [
                      Text('${v.order}', style: t.bodySmall),
                      const SizedBox(width: Space.s8),
                      if (v.aqwal) const LayerBadge(NarrationLayer.aqwal, small: true),
                    ]),
                    if (v.sharh != null) Text(v.sharh!, style: t.bodyMedium),
                  ]),
                ),
              const SizedBox(height: Space.s16),
              if (p.note != null) CalmNotice(title: 'قال ابن هشام', body: p.note, icon: Icons.edit_note),
              if (p.verses.every((v) => v.sharh == null)) ...[
                const SizedBox(height: Space.s12),
                const CalmNotice(title: 'الشرح', body: 'يُضاف شرح الأبيات من مصدر مسمّى بعد المراجعة (CNT-01).', icon: Icons.hourglass_empty),
              ],
            ]),
          ),
        ]);
      }),
    );
  }
}
