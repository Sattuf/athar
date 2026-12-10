import 'package:athar_design_system/athar_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';

/// Fixed path of an event's hero picture. IMAGES_NEEDED.md lists every expected file.
String eventImagePath(String eventId) => 'assets/images/events/$eventId.jpg';

/// The picture of a place for a scene or an event, read from its fixed asset path. Nothing is drawn in code:
/// until the file exists the place shows a plain placeholder with the scene's name. Pictures show places, nature and
/// objects only — never the Prophet ﷺ, a prophet, a companion, or any human figure (AGENTS.md rule 1).
class PlaceImage extends ConsumerWidget {
  const PlaceImage({super.key, required this.asset, required this.label, this.adult = false});
  final String? asset;
  final String label;
  final bool adult;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assets = ref.watch(bundledAssetsProvider).valueOrNull ?? const <String>{};
    final path = asset;
    if (path != null && assets.contains(path)) {
      return Semantics(
        image: true,
        label: label,
        child: Image.asset(path,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            excludeFromSemantics: true,
            errorBuilder: (context, _, __) => _Placeholder(label: label, adult: adult)),
      );
    }
    return _Placeholder(label: label, adult: adult);
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.label, required this.adult});
  final String label;
  final bool adult;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final kids = Theme.of(context).extension<KidsColors>();
    final grown = Theme.of(context).extension<AdultColors>();
    final (bg, fg) = adult || kids == null
        ? (grown?.bgSunken ?? Theme.of(context).colorScheme.surfaceContainerHighest, grown?.textSecondary ?? Theme.of(context).colorScheme.onSurfaceVariant)
        : (kids.surfaceSky, kids.textOnSand);
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: ColoredBox(
        color: bg,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(Space.s12),
            child: FittedBox(
              // small cards (the order game) shrink the placeholder instead of overflowing
              fit: BoxFit.scaleDown,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.landscape_outlined, color: fg, size: Space.s32),
                const SizedBox(height: Space.s4),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: Text(label, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.bodyMedium?.copyWith(color: fg)),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// The picture at the top of an event: its hero image once the file exists, else its title in calligraphy on a plain band.
class EventBanner extends ConsumerWidget {
  const EventBanner({super.key, required this.eventId, required this.title});
  final String eventId;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assets = ref.watch(bundledAssetsProvider).valueOrNull ?? const <String>{};
    if (assets.contains(eventImagePath(eventId))) return PlaceImage(asset: eventImagePath(eventId), label: title, adult: true);
    final c = Theme.of(context).extension<AdultColors>()!;
    return Semantics(
      label: title,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(color: c.bgSunken, border: Border(bottom: BorderSide(color: c.decorGold, width: 2))),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(Space.s16),
            child: Text(title,
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: Fonts.adultDisplay, fontSize: AdultType.title * 1.4, color: c.textGold, fontWeight: FontWeight.w700)),
          ),
        ),
      ),
    );
  }
}
