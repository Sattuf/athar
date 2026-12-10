import 'package:athar_design_system/athar_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';

/// More: search, people, poems, switch user, parents, about the sources and the project's rules.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final services = ref.watch(servicesProvider);
    final profile = ref.watch(activeProfileProvider).valueOrNull;
    return SafeArea(
      child: ListView(padding: const EdgeInsets.all(Space.s16), children: [
        ReadingWidth(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Semantics(header: true, child: Text('المزيد', style: t.headlineSmall)),
            if (profile != null) Text('المستخدم: ${profile.displayName}', style: t.bodySmall),
            const SizedBox(height: Space.s12),
            _Row(Icons.search, 'البحث', () => context.push('/adult/search')),
            _Row(Icons.badge_outlined, 'الأشخاص', () => context.push('/adult/people')),
            _Row(Icons.format_align_justify, 'الشعر', () => context.push('/adult/poems')),
            _Row(Icons.swap_horiz, 'غيّر المستخدم أو العمر', () => context.go('/age')),
            _Row(Icons.lock_outline, 'للوالدين', () => context.go('/parents')),
            const Divider(height: Space.s32),
            Text('عن المصادر', style: t.titleMedium),
            const SizedBox(height: Space.s8),
            Text(
              'الأصل: السيرة النبوية لابن هشام، تحقيق السقا والأبياري وشلبي. لكل خبر رقم الجزء والصفحة؛ المس الرقم لترى نص الكتاب. '
              'نُظهر طبقة الخبر كما في الكتاب (قال ابن إسحاق، قال ابن هشام، شعر، فيه أقوال)، ولا نحكم بصحة أو ضعف.',
              style: t.bodyMedium,
            ),
            const SizedBox(height: Space.s16),
            Text('ضوابط أثَر', style: t.titleMedium),
            const SizedBox(height: Space.s8),
            Text('لا تجسيد للنبي ﷺ ولا لأي صحابي ولا لأي إنسان في زمن الأحداث. لا موسيقى. لا حسابات ولا إعلانات ولا تتبّع؛ كل بياناتك على جهازك.',
                style: t.bodyMedium),
            if (services.problems.isNotEmpty) ...[
              const SizedBox(height: Space.s16),
              CalmNotice(title: 'حزم لم تُثبَّت', body: services.problems.join('\n'), icon: Icons.inventory_2_outlined),
            ],
          ]),
        ),
      ]),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.icon, this.label, this.onTap);
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) =>
      ListTile(leading: Icon(icon), title: Text(label), trailing: const Icon(Icons.chevron_left), onTap: onTap, contentPadding: EdgeInsets.zero);
}
