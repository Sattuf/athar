import 'dart:async';

import 'package:athar_content/athar_content.dart';
import 'package:athar_design_system/athar_design_system.dart';
import 'package:athar_user_data/athar_user_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../shared/async_view.dart';
import 'kids_scope.dart';

/// Seven stations spread evenly over the route, always including the first and the last.
List<RouteStation> walkStations(List<RouteStation> all, {int count = 7}) {
  if (all.length <= count) return all;
  return [for (var i = 0; i < count; i++) all[(i * (all.length - 1) / (count - 1)).round()]];
}

/// K-Walk: tap the glowing star; the guide flies to the next station and its name is revealed (and announced).
class WalkGameScreen extends ConsumerStatefulWidget {
  const WalkGameScreen({super.key});
  @override
  ConsumerState<WalkGameScreen> createState() => _WalkGameScreenState();
}

class _WalkGameScreenState extends ConsumerState<WalkGameScreen> {
  int _at = 0;

  Future<void> _advance(String eventId, List<RouteStation> stops) async {
    if (_at >= stops.length - 1) return;
    setState(() => _at++);
    unawaited(SemanticsService.sendAnnouncement(View.of(context), stops[_at].names.first, TextDirection.rtl));
    if (_at == stops.length - 1) {
      final p = ref.read(activeProfileProvider).valueOrNull;
      if (p != null) {
        final user = ref.read(userDataProvider);
        await user.progress.record(p.id, '$eventId.game.walk', ProgressKind.game, completed: true, stars: 3);
        final now = DateTime.now().toUtc().millisecondsSinceEpoch;
        await user.sessions.add(p.id, 'game:walk', startedAt: now, durationMs: 0);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<KidsColors>()!;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: KidsBar(title: 'امشِ المسار', onClose: () => context.go('/kids')),
      body: AsyncView(ref.watch(kidsEventProvider), data: (event) {
        if (event == null) return const NoContentNotice();
        return AsyncView(ref.watch(routeProvider(event.id)), data: (all) {
          final stops = walkStations(all);
          if (stops.isEmpty) return const NoContentNotice();
          final done = _at == stops.length - 1;
          return LayoutBuilder(builder: (context, box) {
            final h = box.maxHeight - Space.s64 * 2.5;
            Offset pos(int i) => Offset(box.maxWidth * (i.isEven ? .28 : .72), Space.s24 + (stops.length - 1 - i) * h / (stops.length - 1).clamp(1, 99));
            return Stack(children: [
              Positioned.fill(child: ColoredBox(color: c.bgCanvas)),
              for (var i = 0; i < stops.length; i++) ...[
                Positioned(
                  left: pos(i).dx - Sizes.touchKids / 2,
                  top: pos(i).dy,
                  child: i == _at + 1
                      ? Semantics(
                          button: true,
                          label: 'النجمة المضيئة: المحطة التالية',
                          excludeSemantics: true,
                          child: GestureDetector(
                            onTap: () => _advance(event.id, stops),
                            child: Container(
                              width: Sizes.touchYoung,
                              height: Sizes.touchYoung,
                              decoration: BoxDecoration(shape: BoxShape.circle, color: c.surfaceSand,
                                  boxShadow: [BoxShadow(color: c.surfaceSand.withValues(alpha: .6), blurRadius: Space.s24, spreadRadius: Space.s8)]),
                              child: Icon(Icons.star_rounded, color: c.textOnSand, size: Sizes.iconGrid * 1.6),
                            ),
                          ),
                        )
                      : Container(
                          width: Sizes.touchKids,
                          height: Sizes.touchKids,
                          decoration: BoxDecoration(shape: BoxShape.circle, color: i <= _at ? c.surfacePalm : c.surfaceDisabled),
                          child: Icon(i <= _at ? Icons.check_rounded : Icons.circle_outlined, color: c.textOnSand),
                        ),
                ),
                if (i <= _at)
                  Positioned(
                    left: i.isEven ? pos(i).dx + Sizes.touchKids * .7 : Space.s8,
                    right: i.isEven ? Space.s8 : box.maxWidth - pos(i).dx + Sizes.touchKids * .7,
                    top: pos(i).dy + Space.s12,
                    child: Text(stops[i].names.first,
                        textAlign: i.isEven ? TextAlign.left : TextAlign.right,
                        maxLines: 2,
                        style: t.titleMedium?.copyWith(color: c.textPrimary)),
                  ),
              ],
              AnimatedPositioned(
                duration: Motion.of(context, Motion.kidsLong),
                curve: Motion.kidsCurve,
                left: pos(_at).dx - Space.s32,
                top: pos(_at).dy - Space.s64,
                child: const GuideSahm(size: Space.s64),
              ),
              Positioned(
                left: Space.s16,
                right: Space.s16,
                bottom: Space.s16,
                child: done
                    ? KidsButton(label: 'وصلنا قباء! اجمع نجومك', icon: Icons.star_rounded, onPressed: () => context.go('/kids/reward?stars=3'))
                    : Text('المس النجمة المضيئة لتمشي إلى المحطة التالية', textAlign: TextAlign.center, style: t.titleMedium),
              ),
            ]);
          });
        });
      }),
    );
  }
}
