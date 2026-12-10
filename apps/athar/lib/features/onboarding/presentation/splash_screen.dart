import 'package:athar_design_system/athar_design_system.dart';
import 'package:athar_user_data/athar_user_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';

/// Splash: logo, tagline, «ابدأ». First run works offline.
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  static String homeOf(Profile? p) => p == null ? '/age' : (p.isKid ? '/kids' : '/adult');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).extension<AdultColors>()!;
    final profile = ref.watch(activeProfileProvider);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Space.s24),
          child: Column(children: [
            const Spacer(flex: 2),
            Semantics(
              header: true,
              child: Text('أثَر', style: t.displaySmall?.copyWith(fontSize: AdultType.display * 2, color: c.textPrimary)),
            ),
            const SizedBox(height: Space.s8),
            Container(width: Space.s64, height: 2, color: c.decorGold),
            const SizedBox(height: Space.s16),
            Text('سيرة النبي ﷺ، كل معلومة بمصدرها', textAlign: TextAlign.center, style: t.titleMedium?.copyWith(color: c.textSecondary)),
            const Spacer(flex: 3),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: profile.isLoading ? null : () => context.go(homeOf(profile.valueOrNull)),
                child: Text(profile.valueOrNull == null ? 'ابدأ' : 'تابع يا ${profile.valueOrNull!.displayName}'),
              ),
            ),
            if (profile.valueOrNull != null)
              TextButton(onPressed: () => context.go('/age'), child: const Text('غيّر المستخدم')),
            const SizedBox(height: Space.s8),
            Text('يعمل دون إنترنت', style: t.bodySmall),
          ]),
        ),
      ),
    );
  }
}
