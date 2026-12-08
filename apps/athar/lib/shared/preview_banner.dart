import 'package:athar_design_system/athar_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';

/// Permanent strip while a draft pack is open (debug builds only — release builds refuse draft packs).
class PreviewBanner extends ConsumerWidget {
  const PreviewBanner({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(servicesProvider).draftContent) return child;
    final c = AdultColors.light;
    return Column(children: [
      Material(
        color: c.textGold,
        child: SafeArea(
          bottom: false,
          child: Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.s16, vertical: Space.s4),
              child: Row(children: [
                Icon(Icons.edit_note, size: Sizes.iconGrid * .75, color: c.bgSurface),
                const SizedBox(width: Space.s8),
                Expanded(
                  child: Text('نسخة معاينة — المحتوى مسودة لم يعتمدها المراجع الشرعي بعد',
                      style: TextStyle(fontFamily: Fonts.adultUi, fontSize: AdultType.caption, color: c.bgSurface, fontWeight: FontWeight.w600)),
                ),
              ]),
            ),
          ),
        ),
      ),
      Expanded(child: MediaQuery.removePadding(context: context, removeTop: true, child: child)),
    ]);
  }
}
