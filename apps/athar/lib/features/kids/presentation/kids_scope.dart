import 'package:athar_content/athar_content.dart';
import 'package:athar_design_system/athar_design_system.dart';
import 'package:athar_user_data/athar_user_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';

/// Kids subtree: kids theme for the active level. Kids routes never touch the network (rule 6).
class KidsScope extends ConsumerWidget {
  const KidsScope({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = ref.watch(activeProfileProvider).valueOrNull?.level;
    final kidsLevel = switch (level) { ProfileLevel.young => KidsLevel.young, ProfileLevel.teen => KidsLevel.teen, _ => KidsLevel.kids };
    return Theme(data: AppTheme.kids(Theme.of(context).brightness, level: kidsLevel), child: child);
  }
}

/// The reading level kids content is served at (never adult inside /kids).
final kidsLevelProvider = Provider<ReadingLevel>((ref) {
  final l = readingLevelOf(ref.watch(activeProfileProvider).valueOrNull);
  return l == ReadingLevel.adult ? ReadingLevel.kids : l;
});

/// Scene ids the active child has completed.
final completedScenesProvider = Provider<Set<String>>((ref) => {
      for (final p in ref.watch(progressProvider).valueOrNull ?? const <ProgressEntry>[])
        if (p.kind == ProgressKind.scene && p.completed) p.contentId,
    });

/// Kids top bar: title + close/back, parent entry lock.
class KidsBar extends StatelessWidget implements PreferredSizeWidget {
  const KidsBar({super.key, this.title, required this.onClose, this.dark = false});
  final String? title;
  final VoidCallback onClose;
  final bool dark;

  @override
  Size get preferredSize => const Size.fromHeight(Sizes.touchKids + Space.s16);

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<KidsColors>()!;
    final fg = dark ? c.textOnNight : c.textPrimary;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.s16, vertical: Space.s8),
        child: Row(children: [
          if (title != null) Expanded(child: Text(title!, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: fg))) else const Spacer(),
          Semantics(
            button: true,
            label: 'إغلاق',
            excludeSemantics: true,
            child: Material(
              color: c.surfaceDisabled,
              borderRadius: BorderRadius.circular(Radii.kidsMd),
              child: InkWell(
                borderRadius: BorderRadius.circular(Radii.kidsMd),
                onTap: onClose,
                child: SizedBox.square(dimension: Sizes.touchKids, child: Icon(Icons.close_rounded, color: c.textOnSand, size: Sizes.iconGrid * 1.3)),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
