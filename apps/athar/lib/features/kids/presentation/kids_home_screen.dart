import 'package:athar_content/athar_content.dart';
import 'package:athar_design_system/athar_design_system.dart';
import 'package:athar_user_data/athar_user_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../shared/async_view.dart';
import '../../../shared/place_image.dart';
import 'kids_scope.dart';

/// K-Home (kids / teen) or K-Young (4–6), chosen by the active profile's level.
class KidsHomeScreen extends ConsumerWidget {
  const KidsHomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final young = ref.watch(activeProfileProvider).valueOrNull?.level == ProfileLevel.young;
    return young ? const _YoungHome() : const _KidsHome();
  }
}

/// Index of the first scene not yet completed (the one «تابع القصة» opens).
int nextSceneIndex(List<String> sceneIds, Set<String> done) {
  for (var i = 0; i < sceneIds.length; i++) {
    if (!done.contains(sceneIds[i])) return i;
  }
  return 0;
}

class _KidsHome extends ConsumerWidget {
  const _KidsHome();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = Theme.of(context).extension<KidsColors>()!;
    final t = Theme.of(context).textTheme;
    final name = ref.watch(activeProfileProvider).valueOrNull?.displayName;
    return Scaffold(
      body: SafeArea(
        child: AsyncView(ref.watch(kidsEventProvider), data: (event) {
          if (event == null) return const NoContentNotice();
          final stories = ref.watch(kidsEventsProvider).valueOrNull ?? const <SiraEvent>[];
          final hasRoute = ref.watch(routeProvider(event.id)).valueOrNull?.isNotEmpty ?? false;
          final hasQuiz = ref.watch(quizProvider(event.id)).valueOrNull?.isNotEmpty ?? false;
          return AsyncView(ref.watch(scenesProvider(event.id)), data: (scenes) {
            final done = ref.watch(completedScenesProvider);
            final ids = [for (final s in scenes) s.id];
            final count = ids.where(done.contains).length;
            final next = nextSceneIndex(ids, done);
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(padding: const EdgeInsets.all(Space.s16), children: [
                  Row(children: [
                    const GuideSahm(size: Space.s64 * 1.4),
                    const SizedBox(width: Space.s12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(Space.s16),
                        decoration: BoxDecoration(color: c.bgSurface, borderRadius: BorderRadius.circular(Radii.kidsMd)),
                        child: Text(name == null ? 'هيّا نكمل قصة ${event.title}!' : 'هيّا يا $name، نكمل قصة ${event.title}!', style: t.titleMedium),
                      ),
                    ),
                  ]),
                  if (stories.length > 1) ...[
                    const SizedBox(height: Space.s16),
                    Text('القصص', style: t.titleMedium),
                    const SizedBox(height: Space.s8),
                    SizedBox(
                      height: Sizes.touchKids,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: stories.length,
                        separatorBuilder: (_, __) => const SizedBox(width: Space.s8),
                        itemBuilder: (_, i) {
                          final on = stories[i].id == event.id;
                          return Semantics(
                            selected: on,
                            button: true,
                            child: Material(
                              color: on ? c.surfaceSky : c.bgSurface,
                              borderRadius: BorderRadius.circular(Radii.kidsMd),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(Radii.kidsMd),
                                onTap: () => selectKidsEvent(ref, stories[i].id),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: Space.s16),
                                  child: Center(child: Text(stories[i].title, style: t.titleSmall?.copyWith(color: on ? c.textOnSand : c.textPrimary))),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                  const SizedBox(height: Space.s16),
                  if (scenes.isEmpty)
                    const CalmNotice(title: 'القصة قيد المراجعة', body: 'تظهر المشاهد بعد أن يعتمدها المراجع.', icon: Icons.hourglass_empty)
                  else
                    Material(
                      color: c.bgSurface,
                      borderRadius: BorderRadius.circular(Radii.kidsLg),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => context.go('/kids/journey'),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          AspectRatio(aspectRatio: 2.1, child: PlaceImage(asset: scenes[next].imageAsset, label: scenes[next].title)),
                          Padding(
                            padding: const EdgeInsets.all(Space.s16),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(event.title, style: t.headlineSmall),
                              const SizedBox(height: Space.s12),
                              SegmentedProgress(total: scenes.length, done: count, label: '$count من ${scenes.length} محطات'),
                              const SizedBox(height: Space.s8),
                              Text('$count من ${scenes.length} محطات', style: t.titleMedium?.copyWith(color: c.textPalm)),
                            ]),
                          ),
                        ]),
                      ),
                    ),
                  const SizedBox(height: Space.s16),
                  KidsButton(
                    label: 'تابع القصة',
                    icon: Icons.play_arrow_rounded,
                    onPressed: scenes.isEmpty ? null : () => context.go('/kids/story/$next'),
                  ),
                  const SizedBox(height: Space.s16),
                  Row(children: [
                    Expanded(
                      child: KidsButton(
                          label: 'رتّب الأحداث', icon: Icons.linear_scale_rounded, tone: KidsTone.sky, vertical: true, height: Space.s64 * 2,
                          onPressed: scenes.length < 4 ? null : () => context.go('/kids/game/order')),
                    ),
                    const SizedBox(width: Space.s16),
                    Expanded(
                      child: KidsButton(
                          label: 'امشِ المسار', icon: Icons.route_rounded, tone: KidsTone.palm, vertical: true, height: Space.s64 * 2,
                          onPressed: hasRoute ? () => context.go('/kids/game/walk') : null),
                    ),
                  ]),
                  const SizedBox(height: Space.s16),
                  KidsButton(
                      label: 'اختبر نفسك', icon: Icons.quiz_rounded, tone: KidsTone.sand, onPressed: hasQuiz ? () => context.go('/kids/quiz') : null),
                  const SizedBox(height: Space.s24),
                  Center(
                    child: TextButton.icon(
                      onPressed: () => context.go('/parents'),
                      icon: Icon(Icons.lock_outline, color: c.textSecondary),
                      label: Text('للوالدين', style: t.bodySmall?.copyWith(color: c.textSecondary)),
                    ),
                  ),
                ]),
              ),
            );
          });
        }),
      ),
    );
  }
}

/// K-Young: no mandatory text. Each button names itself on the first tap (label grows + is announced; narration
/// audio arrives with AUD-01), and acts on the second tap.
class _YoungHome extends ConsumerStatefulWidget {
  const _YoungHome();
  @override
  ConsumerState<_YoungHome> createState() => _YoungHomeState();
}

class _YoungHomeState extends ConsumerState<_YoungHome> {
  int? _armed;

  void _tap(int i, String label, VoidCallback act) {
    if (_armed == i) {
      act();
    } else {
      setState(() => _armed = i);
      SemanticsService.sendAnnouncement(View.of(context), label, TextDirection.rtl);
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = ref.watch(completedScenesProvider);
    final event = ref.watch(kidsEventProvider).valueOrNull;
    final scenes = event == null ? null : ref.watch(scenesProvider(event.id)).valueOrNull;
    final next = scenes == null ? 0 : nextSceneIndex([for (final s in scenes) s.id], done);
    final hasRoute = event != null && (ref.watch(routeProvider(event.id)).valueOrNull?.isNotEmpty ?? false);
    final stories = ref.watch(kidsEventsProvider).valueOrNull ?? const <SiraEvent>[];
    final buttons = [
      ('اسمع القصة', Icons.headphones_rounded, KidsTone.sand, () => context.go('/kids/story/$next')),
      ('الرحلة', Icons.route_rounded, KidsTone.sky, () => context.go('/kids/journey')),
      ('العب', Icons.extension_rounded, KidsTone.palm, () => context.go(hasRoute ? '/kids/game/walk' : '/kids/game/order')),
      if (stories.length > 1)
        ('قصة أخرى', Icons.auto_stories_rounded, KidsTone.sky, () {
          final i = stories.indexWhere((e) => e.id == event?.id);
          setState(() => _armed = null);
          selectKidsEvent(ref, stories[(i + 1) % stories.length].id);
        }),
    ];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Space.s16),
          child: Column(children: [
            Row(children: [
              const GuideSahm(size: Space.s64),
              const Spacer(),
              IconButton(tooltip: 'للوالدين', onPressed: () => context.go('/parents'), icon: const Icon(Icons.lock_outline)),
            ]),
            for (var i = 0; i < buttons.length; i++) ...[
              const SizedBox(height: Space.s16),
              Expanded(
                child: KidsButton(
                  label: _armed == i ? '${buttons[i].$1} — المس مرة أخرى' : buttons[i].$1,
                  icon: buttons[i].$2,
                  tone: buttons[i].$3,
                  vertical: true,
                  height: double.infinity,
                  onPressed: () => _tap(i, buttons[i].$1, buttons[i].$4),
                ),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}
