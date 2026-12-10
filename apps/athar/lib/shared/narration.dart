import 'package:athar_content/athar_content.dart';
import 'package:athar_design_system/athar_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/providers.dart';
import 'async_view.dart';

NarrationLayer layerOf(Layer l) => NarrationLayer.values.byName(l.name);

/// Our wording, with Qur'an spans (between ﴿ ﴾) set apart in the Qur'an face (Amiri until LEG-02 settles the Mushaf font).
class SiraText extends StatelessWidget {
  const SiraText(this.text, {super.key, this.style, this.trailing = const []});
  final String text;
  final TextStyle? style;
  final List<InlineSpan> trailing;

  static final _quran = RegExp('﴿[^﴾]*﴾');

  @override
  Widget build(BuildContext context) {
    final base = style ?? Theme.of(context).textTheme.bodyLarge!;
    final quran = base.copyWith(fontFamily: Fonts.adultDisplay, height: LineHeights.quran, fontSize: (base.fontSize ?? AdultType.bodyLg) + 2);
    final spans = <InlineSpan>[];
    var i = 0;
    for (final m in _quran.allMatches(text)) {
      if (m.start > i) spans.add(TextSpan(text: text.substring(i, m.start)));
      spans.add(TextSpan(text: m.group(0), style: quran));
      i = m.end;
    }
    if (i < text.length) spans.add(TextSpan(text: text.substring(i)));
    return Text.rich(TextSpan(style: base, children: [...spans, ...trailing]));
  }
}

/// One narrated item: text, its references (first tap), its layer badge.
class NarrationTile extends ConsumerWidget {
  const NarrationTile(this.item, {super.key, this.showQuote = false});
  final NarrationItem item;
  final bool showQuote;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: Space.s16),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: scheme.outlineVariant))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SiraText(item.text, trailing: [
          for (final r in item.refs)
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: SourceRefMarker(vol: r.vol, page: r.page, onTap: () => showSourceSheet(context, r, quote: item.quote)),
            ),
        ]),
        if (showQuote) ...[
          const SizedBox(height: Space.s8),
          Text('«${item.quote}»', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontFamily: Fonts.adultDisplay, color: scheme.onSurfaceVariant)),
        ],
        const SizedBox(height: Space.s8),
        Align(alignment: AlignmentDirectional.centerStart, child: LayerBadge(layerOf(item.layer))),
      ]),
    );
  }
}

/// Citation text exactly as specified on A-Source.
String citation(SourceInfo s, SourceRef r) {
  final editors = s.editors == null ? '' : '، ت. ${s.editors!.split('،').first.trim()} وآخرين';
  return '${s.title}$editors، ${r.vol}/ ${r.page}';
}

/// Second tap of the two-tap rule: book, volume, page, edition, verbatim quote, copy citation.
Future<void> showSourceSheet(BuildContext context, SourceRef r, {String? quote}) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _SourceSheet(r, quote),
    );

class _SourceSheet extends ConsumerWidget {
  const _SourceSheet(this.r, this.quote);
  final SourceRef r;
  final String? quote;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.s24, 0, Space.s24, Space.s24),
        child: AsyncView(ref.watch(sourceProvider(r.sourceId)), data: (s) {
          return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('المصدر', style: t.bodySmall),
            Text(s.title, style: t.headlineSmall),
            const SizedBox(height: Space.s8),
            Row(children: [
              _Fact('الجزء', '${r.vol}'),
              const SizedBox(width: Space.s24),
              _Fact('الصفحة', '${r.page}'),
            ]),
            if (s.editors != null) ...[const SizedBox(height: Space.s8), Text('تحقيق: ${s.editors}', style: t.bodyMedium)],
            if (quote != null) ...[
              const SizedBox(height: Space.s16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(Space.s16),
                decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(Radii.adultMd)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('نص الكتاب', style: t.bodySmall),
                  Text('«$quote»', style: t.bodyLarge?.copyWith(fontFamily: Fonts.adultDisplay)),
                ]),
              ),
            ],
            const SizedBox(height: Space.s16),
            Text(citation(s, r), style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
            const SizedBox(height: Space.s12),
            FilledButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: citation(s, r)));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('نُسخت الإحالة')));
                }
              },
              icon: const Icon(Icons.copy_outlined),
              label: const Text('انسخ الإحالة'),
            ),
          ]);
        }),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        Text(value, textDirection: TextDirection.ltr, style: Theme.of(context).textTheme.titleMedium),
      ]);
}

/// Back button that works when the screen was opened directly (deep link / test).
class BackOrHome extends StatelessWidget {
  const BackOrHome({super.key, this.home = '/adult'});
  final String home;
  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'رجوع',
        icon: const BackButtonIcon(),
        onPressed: () => context.canPop() ? context.pop() : context.go(home),
      );
}
