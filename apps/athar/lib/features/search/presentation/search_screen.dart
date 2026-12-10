import 'dart:async';

import 'package:athar_content/athar_content.dart';
import 'package:athar_core/athar_core.dart';
import 'package:athar_design_system/athar_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../shared/async_view.dart';
import '../../../shared/narration.dart';

/// A resolved hit: what to show and where to go.
final class ResolvedHit {
  const ResolvedHit({required this.hit, required this.title, required this.route, this.item});
  final SearchHit hit;
  final String title;
  final String route;
  final NarrationItem? item;
}

final searchQueryProvider = StateProvider<String>((_) => '');
final searchKindProvider = StateProvider<String?>((_) => null);

final searchResultsProvider = FutureProvider<List<ResolvedHit>>((ref) async {
  final q = ref.watch(searchQueryProvider).trim();
  if (q.isEmpty) return const [];
  final repo = ref.watch(contentProvider);
  final level = readingLevelOf(ref.watch(activeProfileProvider).valueOrNull);
  final hits = await unwrap(repo.search(q, level: level));
  final out = <ResolvedHit>[];
  for (final h in hits) {
    switch (h.kind) {
      case 'item':
        if (await repo.item(h.targetId, level: level) case Ok(:final value)) {
          out.add(ResolvedHit(hit: h, title: value.text, route: '/adult/event/${value.eventId}', item: value));
        }
      case 'person':
        if (await repo.person(h.targetId) case Ok(:final value)) {
          out.add(ResolvedHit(hit: h, title: value.name, route: '/adult/person/${value.id}'));
        }
      case 'place':
        var title = h.targetId;
        for (final e in await ref.read(eventsProvider.future)) {
          if (await repo.places(e.id) case Ok(value: final List<Place> places)) {
            for (final p in places.where((p) => p.id == h.targetId)) {
              title = p.name;
            }
          }
        }
        out.add(ResolvedHit(hit: h, title: title, route: '/adult/map'));
      case 'verse':
        final poemId = h.parentId;
        if (poemId == null) break;
        if (await repo.poem(poemId) case Ok(value: final Poem poem)) {
          final v = poem.verses.where((v) => v.id == h.targetId).firstOrNull;
          out.add(ResolvedHit(hit: h, title: v == null ? poem.title : '${v.sadr} … ${v.ajuz}', route: '/adult/poem/$poemId'));
        }
    }
  }
  return out;
});

/// A-Search: local search only (stated). Filters by kind, layer + ref per hit.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});
  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _c = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _c.text = ref.read(searchQueryProvider);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _c.dispose();
    super.dispose();
  }

  static const _kinds = [(null, 'الكل'), ('item', 'الأخبار'), ('person', 'الأشخاص'), ('place', 'الأماكن'), ('verse', 'الأبيات')];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final kind = ref.watch(searchKindProvider);
    final results = ref.watch(searchResultsProvider);
    return Scaffold(
      appBar: AppBar(
        leading: const BackOrHome(),
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsetsDirectional.only(end: Space.s16),
          child: TextField(
            controller: _c,
            autofocus: true,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'ابحث: الغار، أسماء، قباء…',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _c.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'امسح',
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _c.clear();
                        ref.read(searchQueryProvider.notifier).state = '';
                        setState(() {});
                      }),
              isDense: true,
            ),
            onChanged: (v) {
              setState(() {});
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 250), () => ref.read(searchQueryProvider.notifier).state = v);
            },
            onSubmitted: (v) => ref.read(searchQueryProvider.notifier).state = v,
          ),
        ),
      ),
      body: ReadingWidth(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: Space.s16, vertical: Space.s8),
            child: Row(children: [
              for (final k in _kinds)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: Space.s8),
                  child: ChoiceChip(
                    label: Text(k.$2),
                    selected: kind == k.$1,
                    showCheckmark: false,
                    onSelected: (_) => ref.read(searchKindProvider.notifier).state = k.$1,
                  ),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.s16),
            child: Text('البحث في المحتوى المثبّت على جهازك فقط — لا يُرسل شيء إلى الإنترنت.', style: t.bodySmall),
          ),
          Expanded(
            child: AsyncView(results, data: (list) {
              final shown = kind == null ? list : list.where((r) => r.hit.kind == kind).toList();
              if (ref.watch(searchQueryProvider).trim().isEmpty) return const SizedBox.shrink();
              if (shown.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(Space.s16),
                  child: CalmNotice(title: 'لا نتائج', body: 'جرّب كلمة أقصر أو بلا «ال».', icon: Icons.search_off),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(Space.s16),
                itemCount: shown.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final r = shown[i];
                  final item = r.item;
                  return InkWell(
                    onTap: () => context.push(r.route),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: Space.s12),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(_kindLabel(r.hit.kind), style: t.bodySmall),
                        _Highlighted(text: r.title, query: ref.watch(searchQueryProvider)),
                        if (item != null) ...[
                          const SizedBox(height: Space.s4),
                          Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: Space.s4, children: [
                            LayerBadge(layerOf(item.layer), small: true),
                            for (final ref in item.refs) SourceRefMarker(vol: ref.vol, page: ref.page, onTap: () => showSourceSheet(context, ref, quote: item.quote)),
                          ]),
                        ],
                      ]),
                    ),
                  );
                },
              );
            }),
          ),
        ]),
      ),
    );
  }

  static String _kindLabel(String k) => switch (k) { 'item' => 'خبر', 'person' => 'شخص', 'place' => 'مكان', 'verse' => 'بيت', _ => k };
}

/// Highlights the first query token of 3+ letters inside the text (diacritics-insensitive match on the visible text).
class _Highlighted extends StatelessWidget {
  const _Highlighted({required this.text, required this.query});
  final String text, query;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge;
    final c = Theme.of(context).extension<AdultColors>()!;
    final tokens = searchQueryTokens(query).where((t) => t.length >= 2);
    for (final tok in tokens) {
      final i = normalizeArabic(text).indexOf(tok);
      if (i < 0) continue;
      // Map the index in the normalized string back to the original by walking letters (diacritics are dropped).
      final map = <int>[];
      for (var k = 0; k < text.length; k++) {
        if (normalizeArabic(text[k]).isNotEmpty || text[k] == ' ') map.add(k);
      }
      if (i + tok.length > map.length) break;
      final start = map[i], end = map[i + tok.length - 1] + 1;
      return Text.rich(TextSpan(style: style, children: [
        TextSpan(text: text.substring(0, start)),
        TextSpan(text: text.substring(start, end), style: TextStyle(backgroundColor: c.bgSunken, fontWeight: FontWeight.w700)),
        TextSpan(text: text.substring(end)),
      ]));
    }
    return Text(text, style: style);
  }
}
