import 'package:athar_content/athar_content.dart';
import 'package:athar_design_system/athar_design_system.dart';
import 'package:athar_user_data/athar_user_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../shared/media_widgets.dart';

/// Five-second summary for one child: stations, minutes this week, games, stars.
final class ChildSummary {
  const ChildSummary({required this.stations, required this.totalStations, required this.minutes, required this.games, required this.stars, required this.done});
  final int stations, totalStations, minutes, games, stars;
  final Set<String> done;
}

final selectedChildProvider = StateProvider<String?>((_) => null);

final childSummaryProvider = FutureProvider.family<ChildSummary, String>((ref, profileId) async {
  final user = ref.watch(userDataProvider);
  ref.watch(progressProvider); // refresh with progress
  final progress = await user.progress.forProfile(profileId);
  final weekAgo = DateTime.now().toUtc().subtract(const Duration(days: 7)).millisecondsSinceEpoch;
  final time = await user.sessions.totalSince(profileId, weekAgo);
  final event = await ref.watch(kidsEventProvider.future);
  final scenes = event == null ? const <Scene>[] : await ref.watch(scenesProvider(event.id).future);
  final done = {for (final p in progress) if (p.kind == ProgressKind.scene && p.completed) p.contentId};
  return ChildSummary(
    stations: done.length,
    totalStations: scenes.length,
    minutes: time.inMinutes,
    games: progress.where((p) => p.kind == ProgressKind.game && p.completed).length,
    stars: progress.fold(0, (s, p) => s + p.stars),
    done: done,
  );
});

/// P-Dashboard: child chips; summary card; station list; level and sound shortcuts.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).extension<AdultColors>()!;
    final kids = (ref.watch(profilesProvider).valueOrNull ?? const <Profile>[]).where((p) => p.isKid).toList();
    final selectedId = ref.watch(selectedChildProvider) ?? (kids.isEmpty ? null : kids.first.id);
    final selected = kids.where((k) => k.id == selectedId).firstOrNull;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: 'رجوع', icon: const BackButtonIcon(), onPressed: () => context.go('/')),
        title: const Text('لوحة الوالدين'),
        actions: [IconButton(tooltip: 'الإعدادات', icon: const Icon(Icons.settings_outlined), onPressed: () => context.go('/parents/settings'))],
      ),
      body: ListView(padding: const EdgeInsets.all(Space.s16), children: [
        ReadingWidth(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (kids.isEmpty)
              const CalmNotice(title: 'لا ملف طفل بعد', body: 'أنشئ ملفًا من شاشة «من سيستخدم أثَر؟». يبقى كل شيء على هذا الجهاز.', icon: Icons.badge_outlined)
            else ...[
              Wrap(spacing: Space.s8, children: [
                for (final k in kids)
                  ChoiceChip(
                    avatar: const Icon(Icons.badge_outlined),
                    label: Text(k.displayName),
                    selected: k.id == selectedId,
                    showCheckmark: false,
                    onSelected: (_) => ref.read(selectedChildProvider.notifier).state = k.id,
                  ),
              ]),
              const SizedBox(height: Space.s16),
              if (selected != null)
                Consumer(builder: (context, ref, _) {
                  final s = ref.watch(childSummaryProvider(selected.id)).valueOrNull;
                  if (s == null) return const LinearProgressIndicator();
                  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Card(
                      color: c.bgSurface,
                      child: Padding(
                        padding: const EdgeInsets.all(Space.s16),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('هذا الأسبوع', style: t.bodySmall),
                          Text('${selected.displayName}: ${s.stations} من ${s.totalStations} محطات', style: t.headlineSmall?.copyWith(fontSize: AdultType.heading)),
                          const SizedBox(height: Space.s12),
                          Row(children: [
                            _Stat('دقيقة', '${s.minutes}'),
                            _Stat('لعبة', '${s.games}'),
                            _Stat('نجمة', '${s.stars}'),
                          ]),
                        ]),
                      ),
                    ),
                    const SizedBox(height: Space.s16),
                    Text('المحطات', style: t.titleMedium),
                    Consumer(builder: (context, ref, _) {
                      final event = ref.watch(kidsEventProvider).valueOrNull;
                      final scenes = event == null ? null : ref.watch(scenesProvider(event.id)).valueOrNull;
                      return Column(children: [
                        for (final sc in scenes ?? const <Scene>[])
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(s.done.contains(sc.id) ? Icons.check_circle : Icons.radio_button_unchecked,
                                color: s.done.contains(sc.id) ? c.actionPrimary : c.textSecondary),
                            title: Text(sc.title),
                          ),
                      ]);
                    }),
                    const SizedBox(height: Space.s8),
                    Text('المستوى', style: t.titleMedium),
                    const SizedBox(height: Space.s8),
                    SegmentedButton<ProfileLevel>(
                      segments: const [
                        ButtonSegment(value: ProfileLevel.young, label: Text('صغار')),
                        ButtonSegment(value: ProfileLevel.kids, label: Text('أطفال')),
                        ButtonSegment(value: ProfileLevel.teen, label: Text('فتيان')),
                      ],
                      selected: {selected.level},
                      onSelectionChanged: (v) async {
                        await ref.read(userDataProvider).profiles.setLevel(selected.id, v.first);
                        ref.invalidate(profilesProvider);
                        ref.invalidate(activeProfileProvider);
                      },
                    ),
                    const SizedBox(height: Space.s16),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await activateProfile(ref, existing: selected);
                        if (context.mounted) context.go('/kids');
                      },
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text('افتح أثَر لـ ${selected.displayName}'),
                    ),
                  ]);
                }),
            ],
            const SizedBox(height: Space.s24),
            Text('فيديوهات للأطفال، تُشاهد مع الوالدين', style: t.titleMedium),
            Text('لا تظهر في شاشات الأطفال. يعتمدها المراجع بعد التحقق من خلوّها من التجسيد والموسيقى، وتُفتح في مشغّل YouTube المضمّن.',
                style: t.bodySmall),
            const SizedBox(height: Space.s8),
            Consumer(builder: (context, ref, _) {
              final event = ref.watch(kidsEventProvider).valueOrNull;
              if (event == null) return const SizedBox.shrink();
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(event.title, style: t.labelLarge?.copyWith(color: c.textGold)),
                VideoList(eventId: event.id, audience: 'kids'),
              ]);
            }),
            const SizedBox(height: Space.s24),
            Text('لا حسابات ولا تتبّع: هذه الأرقام محسوبة على هذا الجهاز ولا تغادره.', style: t.bodySmall),
          ]),
        ),
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(children: [
          Text(value, style: Theme.of(context).textTheme.headlineSmall),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ]),
      );
}
