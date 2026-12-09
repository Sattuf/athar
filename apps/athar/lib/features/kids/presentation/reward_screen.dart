import 'package:athar_design_system/athar_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';

/// K-Reward: guide celebrates (≤ 2 s), stars, badge, certificate card, home. Success sound is non-musical (AUD-01).
class RewardScreen extends ConsumerStatefulWidget {
  const RewardScreen({super.key, required this.stars});
  final int stars;
  @override
  ConsumerState<RewardScreen> createState() => _RewardScreenState();
}

class _RewardScreenState extends ConsumerState<RewardScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(vsync: this);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _a.duration = Motion.of(context, Motion.celebrateMax);
    if (!_a.isAnimating && _a.value == 0) _a.forward();
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<KidsColors>()!;
    final t = Theme.of(context).textTheme;
    final name = ref.watch(activeProfileProvider).valueOrNull?.displayName ?? 'صديق سَهْم';
    final stars = widget.stars.clamp(0, 3);
    final story = ref.watch(kidsEventProvider).valueOrNull?.title ?? 'القصة';
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(padding: const EdgeInsets.all(Space.s24), shrinkWrap: true, children: [
              ScaleTransition(
                scale: CurvedAnimation(parent: _a, curve: Motion.kidsCurve),
                child: const Center(child: GuideSahm(size: Space.s64 * 2.2, mood: GuideMood.celebrate)),
              ),
              const SizedBox(height: Space.s16),
              Text('أحسنت!', textAlign: TextAlign.center, style: t.displaySmall),
              const SizedBox(height: Space.s8),
              Center(child: StarsRow(stars: stars, size: Sizes.touchKids)),
              const SizedBox(height: Space.s24),
              Container(
                padding: const EdgeInsets.all(Space.s24),
                decoration: BoxDecoration(
                  color: c.bgSurface,
                  borderRadius: BorderRadius.circular(Radii.kidsLg),
                  border: Border.all(color: c.surfaceSand, width: 4),
                ),
                child: Column(children: [
                  Icon(Icons.workspace_premium_rounded, color: c.textSand, size: Sizes.touchKids),
                  Text('وسام $story', style: t.titleMedium?.copyWith(color: c.textOnSurface)),
                  const SizedBox(height: Space.s8),
                  Text('يشهد سَهْم أن $name أتمّ قصة $story.',
                      textAlign: TextAlign.center, style: t.bodyLarge?.copyWith(color: c.textOnSurface)),
                ]),
              ),
              const SizedBox(height: Space.s24),
              KidsButton(label: 'إلى البيت', icon: Icons.home_rounded, onPressed: () => context.go('/kids')),
            ]),
          ),
        ),
      ),
    );
  }
}
