import 'package:athar_content/athar_content.dart';
import 'package:athar_design_system/athar_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../shared/async_view.dart';

/// A-Timeline: every event of the Sira in the book's order (dot = event, big dot = the one being read). The current
/// event shows its sections under it. No date that the source does not state: an event without one shows none.
class TimelineScreen extends ConsumerWidget {
  const TimelineScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final current = ref.watch(currentEventProvider).valueOrNull;
    return SafeArea(
      child: AsyncView(ref.watch(eventsProvider), data: (events) {
        if (events.isEmpty) return const NoContentNotice();
        return ListView(padding: const EdgeInsets.all(Space.s16), children: [
          ReadingWidth(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Semantics(header: true, child: Text('الخط الزمني', style: t.headlineSmall)),
              const SizedBox(height: Space.s4),
              Text('${events.length} حدثًا بترتيب السيرة', style: t.bodyMedium),
              Text('لا نضع تاريخًا لم يذكره المصدر.', style: t.bodySmall),
              const SizedBox(height: Space.s24),
              for (var i = 0; i < events.length; i++)
                _EventStep(event: events[i], first: i == 0, last: i == events.length - 1, current: events[i].id == current?.id),
            ]),
          ),
        ]);
      }),
    );
  }
}

class _EventStep extends ConsumerWidget {
  const _EventStep({required this.event, required this.first, required this.last, required this.current});
  final SiraEvent event;
  final bool first, last, current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = Theme.of(context).extension<AdultColors>()!;
    final t = Theme.of(context).textTheme;
    final dotSize = current ? Space.s24 : Space.s16;
    final line = Container(color: c.borderStrong, width: 2);
    final date = [event.dateHijri, event.dateGregorian].whereType<String>().where((s) => s.isNotEmpty).join(' · '); // hijri first
    void open() {
      selectEvent(ref, event.id);
      context.push('/adult/event/${event.id}');
    }

    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: Space.s32,
          child: Column(children: [
            SizedBox(height: Space.s12, child: first ? null : Center(child: line)),
            Container(
              width: dotSize,
              height: dotSize,
              decoration: BoxDecoration(
                color: current ? c.actionPrimary : c.bgSurface,
                shape: BoxShape.circle,
                border: Border.all(color: c.actionPrimary, width: 2),
              ),
            ),
            Expanded(child: last ? const SizedBox() : Center(child: line)),
          ]),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: Space.s12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Semantics(
                button: true,
                label: '${event.title}${current ? '، تقرأه الآن' : ''}',
                excludeSemantics: true,
                child: InkWell(
                  onTap: open,
                  borderRadius: BorderRadius.circular(Radii.adultMd),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: Sizes.touchAdult),
                    child: Padding(
                      padding: const EdgeInsets.all(Space.s8),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(event.title, style: t.titleMedium?.copyWith(fontWeight: current ? FontWeight.w700 : null)),
                        if (date.isNotEmpty) Text(date, style: t.bodySmall),
                      ]),
                    ),
                  ),
                ),
              ),
              if (current)
                for (final s in event.sections)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: Space.s16),
                    child: Text('• ${s.title}', style: t.bodySmall),
                  ),
            ]),
          ),
        ),
      ]),
    );
  }
}
