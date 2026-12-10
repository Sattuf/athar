import 'package:athar_design_system/athar_design_system.dart';
import 'package:athar_user_data/athar_user_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../shared/narration.dart';
import 'splash_screen.dart';

/// Age: 4 cards (young / kids / teen / adult) + parent entry. The choice is saved to the active profile.
class AgeScreen extends ConsumerWidget {
  const AgeScreen({super.key});

  Future<void> _choose(BuildContext context, WidgetRef ref, ProfileLevel level) async {
    String? name;
    if (level != ProfileLevel.adult) {
      name = await showDialog<String>(context: context, builder: (_) => const _NameDialog());
      if (name == null) return; // cancelled
    }
    final p = await activateProfile(ref, name: name ?? 'قارئ', create: level);
    if (context.mounted) context.go(SplashScreen.homeOf(p));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final a = Theme.of(context).extension<AdultColors>()!;
    const k = KidsColors.light;
    final existing = ref.watch(profilesProvider).valueOrNull ?? const [];
    return Scaffold(
      appBar: AppBar(leading: const BackOrHome(home: '/'), title: const Text('من سيستخدم أثَر؟'), centerTitle: true),
      body: ListView(padding: const EdgeInsets.all(Space.s16), children: [
        Text('نختار لك الشكل والأسلوب المناسبين. يمكنك التغيير لاحقًا من الإعدادات.', style: t.bodyLarge?.copyWith(color: a.textSecondary)),
        const SizedBox(height: Space.s16),
        if (existing.isNotEmpty) ...[
          Text('على هذا الجهاز', style: t.titleMedium),
          const SizedBox(height: Space.s8),
          Wrap(spacing: Space.s8, runSpacing: Space.s8, children: [
            for (final p in existing)
              ActionChip(
                avatar: const Icon(Icons.badge_outlined), // name-tag icon: no person glyphs (rule 1)
                label: Text(p.displayName),
                onPressed: () async {
                  await activateProfile(ref, existing: p);
                  if (context.mounted) context.go(SplashScreen.homeOf(p));
                },
              ),
          ]),
          const SizedBox(height: Space.s16),
        ],
        _AgeCard(title: 'صغار · 4–6', subtitle: 'استماع ولمس، بلا قراءة', icon: Icons.headphones_outlined, bg: k.surfaceSand, fg: k.textOnSand,
            onTap: () => _choose(context, ref, ProfileLevel.young)),
        _AgeCard(title: 'أطفال · 7–9', subtitle: 'قصة وألعاب بجمل قصيرة', icon: Icons.star_outline_rounded, bg: k.surfaceSky, fg: k.textOnSand,
            onTap: () => _choose(context, ref, ProfileLevel.kids)),
        _AgeCard(title: 'فتيان · 10–12', subtitle: 'تحديات ومعلومات أكثر', icon: Icons.map_outlined, bg: k.surfacePalm, fg: k.textOnSand,
            onTap: () => _choose(context, ref, ProfileLevel.teen)),
        _AgeCard(title: 'كبار', subtitle: 'القصة والمصادر والروايات', icon: Icons.menu_book_outlined, bg: a.actionPrimary, fg: a.textOnPrimary,
            onTap: () => _choose(context, ref, ProfileLevel.adult)),
        const SizedBox(height: Space.s8),
        OutlinedButton.icon(onPressed: () => context.go('/parents'), icon: const Icon(Icons.lock_outline), label: const Text('أنا والد أو والدة')),
      ]),
    );
  }
}

class _AgeCard extends StatelessWidget {
  const _AgeCard({required this.title, required this.subtitle, required this.icon, required this.bg, required this.fg, required this.onTap});
  final String title, subtitle;
  final IconData icon;
  final Color bg, fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s12),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(Radii.kidsMd),
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.kidsMd),
          onTap: onTap,
          child: Semantics(
            button: true,
            label: '$title، $subtitle',
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.s24, vertical: Space.s32),
              child: Row(children: [
                Icon(icon, color: fg, size: Sizes.iconGrid * 1.6),
                const SizedBox(width: Space.s16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: t.titleMedium?.copyWith(color: fg, fontWeight: FontWeight.w700)),
                    Text(subtitle, style: t.bodyMedium?.copyWith(color: fg)),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog();
  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final _c = TextEditingController();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('ما اسم البطل؟'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextField(controller: _c, maxLength: 40, autofocus: true, decoration: const InputDecoration(hintText: 'اختياري')),
          Text('يبقى الاسم على هذا الجهاز فقط.', style: Theme.of(context).textTheme.bodySmall),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(context, _c.text.trim().isEmpty ? 'صديق سَهْم' : _c.text.trim()), child: const Text('هيا')),
        ],
      );
}
