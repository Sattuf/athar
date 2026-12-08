import 'package:athar_content/athar_content.dart';
import 'package:athar_design_system/athar_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../shared/async_view.dart';

/// A-Timeline: vertical on phone, horizontal ≥ 1024. Dot = event, bar = period, big dot = selected.
/// No date that the source does not state: only the event's own date is shown; sections carry order, not dates.
class TimelineScreen extends ConsumerWidget {
  const TimelineScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    return SafeArea(
      child: AsyncView(ref.watch(currentEventProvider), data: (event) {
        if (event == null) return const NoContentNotice();
        final wide = MediaQuery.sizeOf(context).width >= 1024;
        final steps = [for (final s in event.sections) s];
        return ListView(padding: const EdgeInsets.all(Space.s16), children: [
          Semantics(header: true, child: Text('الخط الزمني', style: t.headlineSmall)),
          const SizedBox(height: Space.s4),
          Text('${event.title} · ${event.dateHijri ?? ''}', style: t.bodyMedium),
          Text('لا نضع تاريخًا لم يذكره المصدر؛ الأقسام مرتّبة كما في الكتاب.', style: t.bodySmall),
          const SizedBox(height: Space.s24),
          if (wide)
            SizedBox(
              height: Space.s64 * 2.5,
              child: Row(children: [for (var i = 0; i < steps.length; i++) Expanded(child: _Step(event: event, s: steps[i], i: i, horizontal: true, last: i == steps.length - 1))]),
            )
          else
            for (var i = 0; i < steps.length; i++) _Step(event: event, s: steps[i], i: i, horizontal: false, last: i == steps.length - 1),
          const SizedBox(height: Space.s24),
          const CalmNotice(title: 'أحداث أخرى قريبًا', body: 'يتسع الخط الزمني لبقية السيرة حين تُعتمد أحداثها.', icon: Icons.lock_outline),
        ]);
      }),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.event, required this.s, required this.i, required this.horizontal, required this.last});
  final SiraEvent event;
  final Section s;
  final int i;
  final bool horizontal, last;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<AdultColors>()!;
    final t = Theme.of(context).textTheme;
    final selected = i == 0;
    final dotSize = selected ? Space.s24 : Space.s16;
    final dot = Container(
      width: dotSize,
      height: dotSize,
      decoration: BoxDecoration(color: selected ? c.actionPrimary : c.bgSurface, shape: BoxShape.circle, border: Border.all(color: c.actionPrimary, width: 2)),
    );
    final line = Container(color: c.borderStrong, width: horizontal ? null : 2, height: horizontal ? 2 : null);
    final label = Column(crossAxisAlignment: horizontal ? CrossAxisAlignment.center : CrossAxisAlignment.start, children: [
      Text(s.title, style: t.titleMedium, textAlign: horizontal ? TextAlign.center : TextAlign.start),
      Text('القسم ${i + 1}', style: t.bodySmall),
    ]);
    final tap = InkWell(onTap: () => context.push('/adult/event/${event.id}'), child: Padding(padding: const EdgeInsets.all(Space.s8), child: label));
    if (horizontal) {
      return Column(children: [
        SizedBox(height: Space.s24, child: Row(children: [Expanded(child: i == 0 ? const SizedBox() : line), dot, Expanded(child: last ? const SizedBox() : line)])),
        tap,
      ]);
    }
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: Space.s32,
          child: Column(children: [
            SizedBox(height: Space.s12, child: i == 0 ? null : Center(child: line)),
            dot,
            Expanded(child: last ? const SizedBox() : Center(child: line)),
          ]),
        ),
        Expanded(child: Padding(padding: const EdgeInsets.only(bottom: Space.s16), child: tap)),
      ]),
    );
  }
}
