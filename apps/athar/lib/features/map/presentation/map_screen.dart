import 'dart:math' as math;

import 'package:athar_content/athar_content.dart';
import 'package:athar_design_system/athar_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../shared/async_view.dart';
import '../../../shared/narration.dart';

/// A-Map: atlas style, the route of the current event when it has one (else the first event that has one), as
/// Ibn Isḥāq gives it. Schematic until GEO-01 verifies coordinates:
/// every station without verified coordinates is drawn as approximate (hollow marker), never as a precise point.
class MapScreen extends ConsumerWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    return SafeArea(
      child: AsyncView(ref.watch(mapEventProvider), data: (event) {
        if (event == null) return const NoContentNotice();
        return AsyncView(ref.watch(routeProvider(event.id)), data: (stations) {
          final refs = ref.watch(routeRefsProvider(event.id)).valueOrNull ?? const <SourceRef>[];
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.s16, Space.s16, Space.s16, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Semantics(header: true, child: Text('المسار · ${event.title}', style: t.headlineSmall)),
                Text.rich(TextSpan(style: t.bodySmall, children: [
                  TextSpan(text: 'الطريق كما رواه ابن إسحاق · ${stations.length} محطة · مخطط تقريبي حتى تُحقَّق المواضع'),
                  for (final r in refs)
                    WidgetSpan(alignment: PlaceholderAlignment.middle, child: SourceRefMarker(vol: r.vol, page: r.page, onTap: () => showSourceSheet(context, r))),
                ])),
              ]),
            ),
            Expanded(child: _RouteMap(stations: stations, refs: refs)),
          ]);
        });
      }),
    );
  }
}

class _RouteMap extends StatelessWidget {
  const _RouteMap({required this.stations, required this.refs});
  final List<RouteStation> stations;
  final List<SourceRef> refs;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<AdultColors>()!;
    return LayoutBuilder(builder: (context, box) {
      const rowH = Space.s64;
      final height = math.max(box.maxHeight, stations.length * rowH + Space.s64);
      final w = box.maxWidth;
      // Zig-zag from Makkah (top, south) to Qubāʾ (bottom, north) — schematic, not geographic.
      Offset at(int i) => Offset(w * (i.isEven ? .3 : .7) + (i % 4 == 1 ? -w * .1 : 0), Space.s32 + i * rowH);
      return SingleChildScrollView(
        child: SizedBox(
          height: height,
          child: Stack(children: [
            Positioned.fill(child: CustomPaint(painter: _PathPainter([for (var i = 0; i < stations.length; i++) at(i)], c))),
            for (var i = 0; i < stations.length; i++)
              Positioned(
                left: at(i).dx - Sizes.touchAdult / 2,
                top: at(i).dy - Sizes.touchAdult / 2,
                child: _Marker(station: stations[i], first: i == 0, last: i == stations.length - 1, onTap: () => _sheet(context, stations[i])),
              ),
            for (var i = 0; i < stations.length; i++)
              Positioned(
                top: at(i).dy - Space.s12,
                // label on the far side of its marker, away from the path
                left: at(i).dx < w / 2 ? at(i).dx + Sizes.touchAdult / 2 : Space.s8,
                right: at(i).dx < w / 2 ? Space.s8 : w - at(i).dx + Sizes.touchAdult / 2,
                child: Text(stations[i].names.first,
                    textAlign: at(i).dx < w / 2 ? TextAlign.left : TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: c.textPrimary)),
              ),
          ]),
        ),
      );
    });
  }

  void _sheet(BuildContext context, RouteStation s) => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (context) {
          final t = Theme.of(context).textTheme;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Space.s24, 0, Space.s24, Space.s24),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('المحطة ${s.order}', style: t.bodySmall),
                Text(s.names.first, style: t.headlineSmall),
                if (s.names.length > 1) ...[
                  const SizedBox(height: Space.s8),
                  const LayerBadge(NarrationLayer.aqwal),
                  const SizedBox(height: Space.s4),
                  Text('وفي الكتاب أيضًا: ${s.names.skip(1).join('، ')}', style: t.bodyMedium),
                ],
                const SizedBox(height: Space.s12),
                Text(s.lat == null ? 'الموضع على الخريطة تقريبي، ولم يُحقَّق بعد من كتب البلدان.' : 'الإحداثيات: ${s.lat}، ${s.lng}', style: t.bodySmall),
                const SizedBox(height: Space.s8),
                Wrap(children: [for (final r in refs) SourceRefMarker(vol: r.vol, page: r.page, onTap: () => showSourceSheet(context, r))]),
              ]),
            ),
          );
        },
      );
}

class _Marker extends StatelessWidget {
  const _Marker({required this.station, required this.first, required this.last, required this.onTap});
  final RouteStation station;
  final bool first, last;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<AdultColors>()!;
    final approximate = station.lat == null;
    final big = first || last;
    return Semantics(
      button: true,
      label: 'المحطة ${station.order}: ${station.names.first}${approximate ? '، موضع تقريبي' : ''}',
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: Sizes.touchAdult / 2,
        child: SizedBox.square(
          dimension: Sizes.touchAdult,
          child: Center(
            child: Container(
              width: big ? Space.s24 : Space.s16,
              height: big ? Space.s24 : Space.s16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: approximate ? c.bgSurface : c.actionPrimary,
                border: Border.all(color: big ? c.iconGold : c.actionPrimary, width: 2.5),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PathPainter extends CustomPainter {
  _PathPainter(this.points, this.c);
  final List<Offset> points;
  final AdultColors c;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i];
      path.quadraticBezierTo(a.dx, (a.dy + b.dy) / 2, b.dx, b.dy);
    }
    final paint = Paint()
      ..color = c.layerHisham
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    // dashed: the line itself is schematic
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 12) {
        canvas.drawPath(m.extractPath(d, math.min(d + 7, m.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PathPainter old) => old.points != points;
}
