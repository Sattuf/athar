import 'package:athar_design_system/athar_design_system.dart';
import 'package:athar_user_data/athar_user_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../shared/async_view.dart';
import 'kids_home_screen.dart';
import 'kids_scope.dart';

/// K-Journey: stations on a winding path — done (palm + check + stars), current (bigger, halo, guide pointing), locked (lock).
class JourneyScreen extends ConsumerWidget {
  const JourneyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = Theme.of(context).extension<KidsColors>()!;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: KidsBar(title: ref.watch(kidsEventProvider).valueOrNull?.title ?? 'الرحلة', onClose: () => context.go('/kids')),
      body: AsyncView(ref.watch(kidsEventProvider), data: (event) {
        if (event == null) return const NoContentNotice();
        return AsyncView(ref.watch(scenesProvider(event.id)), data: (scenes) {
          final done = ref.watch(completedScenesProvider);
          final stars = {
            for (final p in ref.watch(progressProvider).valueOrNull ?? const <ProgressEntry>[]) p.contentId: p.stars,
          };
          final current = nextSceneIndex([for (final s in scenes) s.id], done);
          return ListView.builder(
            padding: const EdgeInsets.all(Space.s24),
            itemCount: scenes.length,
            itemBuilder: (context, i) {
              final s = scenes[i];
              final isDone = done.contains(s.id);
              final isCurrent = i == current && !isDone;
              final locked = !isDone && !isCurrent;
              final size = isCurrent ? Sizes.touchYoung * 1.4 : Sizes.touchYoung;
              final alignStart = i.isEven;
              final node = Semantics(
                button: !locked,
                label: '${s.title}، ${isDone ? 'تمّت' : (isCurrent ? 'المحطة الحالية' : 'مقفلة')}',
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: locked ? null : () => context.go('/kids/story/$i'),
                  child: Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDone ? c.surfacePalm : (isCurrent ? c.surfaceSand : c.surfaceDisabled),
                      boxShadow: isCurrent ? [BoxShadow(color: c.surfaceSand.withValues(alpha: .5), blurRadius: Space.s24, spreadRadius: Space.s8)] : null,
                    ),
                    child: Icon(isDone ? Icons.check_rounded : (locked ? Icons.lock_rounded : Icons.play_arrow_rounded),
                        color: c.textOnSand, size: Sizes.iconGrid * 1.4),
                  ),
                ),
              );
              return Padding(
                padding: const EdgeInsets.only(bottom: Space.s24),
                child: Row(
                  mainAxisAlignment: alignStart ? MainAxisAlignment.start : MainAxisAlignment.end,
                  children: [
                    if (!alignStart && isCurrent) const GuideSahm(size: Space.s64, mood: GuideMood.pointing),
                    node,
                    const SizedBox(width: Space.s12),
                    Flexible(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${i + 1}. ${s.title}', style: t.titleMedium?.copyWith(color: locked ? c.textSecondary : c.textPrimary)),
                        if (isDone) StarsRow(stars: stars[s.id] ?? 1),
                      ]),
                    ),
                    if (alignStart && isCurrent) const GuideSahm(size: Space.s64, mood: GuideMood.pointing),
                  ],
                ),
              );
            },
          );
        });
      }),
    );
  }
}
