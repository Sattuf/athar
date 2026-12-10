import 'dart:convert';

import 'package:athar_content/athar_content.dart';
import 'package:athar_design_system/athar_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../shared/async_view.dart';
import '../../../shared/narration.dart';

/// The real base map (Natural Earth shaded relief, public domain) and the geographic box it covers, read from
/// assets/maps/hejaz.json so the picture and its coordinates never drift apart.
final class BaseMap {
  const BaseMap(
      {required this.asset, required this.west, required this.east, required this.south, required this.north, required this.aspect, required this.source});
  final String asset;
  final double west, east, south, north;
  final double aspect; // width / height of the picture
  final String source;

  bool contains(double lat, double lng) => lat >= south && lat <= north && lng >= west && lng <= east;

  /// Equirectangular, like the source raster: a fraction (0..1) of the picture's width and height.
  Offset fraction(double lat, double lng) => Offset((lng - west) / (east - west), (north - lat) / (north - south));
}

const _mapJson = 'assets/maps/hejaz.json';

final baseMapProvider = FutureProvider<BaseMap?>((ref) async {
  try {
    final j = jsonDecode(await rootBundle.loadString(_mapJson, cache: false)) as Map<String, Object?>;
    double n(String k) => (j[k]! as num).toDouble();
    return BaseMap(
      asset: 'assets/maps/hejaz.jpg',
      west: n('west'),
      east: n('east'),
      south: n('south'),
      north: n('north'),
      aspect: n('width') / n('height'),
      source: j['source']! as String,
    );
  } on Object {
    return null; // no map bundled: the station list still works
  }
});

/// The event shown on the map; null = the current event if it has a route, else the first one that has.
final selectedMapEventProvider = StateProvider<String?>((_) => null);

/// A-Map: the route of an event as Ibn Isḥāq gives it, on a real relief map. Only stations whose coordinates come
/// from a cited source are placed; the rest stay in the list until they are researched. The dotted line joins the
/// placed stations in the book's order — it is not the road itself.
class MapScreen extends ConsumerWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final routeEvents = ref.watch(routeEventsProvider).valueOrNull ?? const <SiraEvent>[];
    final chosen = ref.watch(selectedMapEventProvider);
    final fallback = ref.watch(mapEventProvider);
    return SafeArea(
      child: AsyncView(fallback, data: (def) {
        final event = routeEvents.where((e) => e.id == chosen).firstOrNull ?? def;
        if (event == null) return const NoContentNotice();
        return AsyncView(ref.watch(routeProvider(event.id)), data: (stations) {
          final refs = ref.watch(routeRefsProvider(event.id)).valueOrNull ?? const <SourceRef>[];
          final places = ref.watch(placesProvider(event.id)).valueOrNull ?? const <Place>[];
          final placed = stations.where((s) => s.lat != null).length;
          return ListView(padding: const EdgeInsets.all(Space.s16), children: [
            Semantics(header: true, child: Text('المسار · ${event.title}', style: t.headlineSmall)),
            if (routeEvents.length > 1) ...[
              const SizedBox(height: Space.s8),
              Wrap(spacing: Space.s8, children: [
                for (final e in routeEvents)
                  ChoiceChip(
                    label: Text(e.title),
                    selected: e.id == event.id,
                    showCheckmark: false,
                    onSelected: (_) => ref.read(selectedMapEventProvider.notifier).state = e.id,
                  ),
              ]),
            ],
            const SizedBox(height: Space.s8),
            Text.rich(TextSpan(style: t.bodySmall, children: [
              TextSpan(text: 'الطريق كما رواه ابن إسحاق · ${stations.length} محطة، منها $placed على الخريطة'),
              for (final r in refs)
                WidgetSpan(alignment: PlaceholderAlignment.middle, child: SourceRefMarker(vol: r.vol, page: r.page, onTap: () => showSourceSheet(context, r))),
            ])),
            const SizedBox(height: Space.s12),
            AsyncView(ref.watch(baseMapProvider), data: (map) {
              if (map == null) return const SizedBox.shrink();
              return _GeoMap(map: map, stations: stations, places: places, onStation: (s) => _sheet(context, s, refs));
            }),
            const SizedBox(height: Space.s8),
            const _Legend(),
            const SizedBox(height: Space.s16),
            Text('المحطات بالترتيب', style: t.titleMedium),
            for (final s in stations)
              ListTile(
                contentPadding: EdgeInsets.zero,
                minTileHeight: Sizes.touchAdult,
                leading: _Dot(placed: s.lat != null, big: s == stations.first || s == stations.last),
                title: Text('${s.order}. ${s.names.first}'),
                subtitle: s.lat == null ? const Text('لم يُحدَّد موضعه بمصدر بعد') : null,
                onTap: () => _sheet(context, s, refs),
              ),
          ]);
        });
      }),
    );
  }

  void _sheet(BuildContext context, RouteStation s, List<SourceRef> refs) => showModalBottomSheet<void>(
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
                Text(
                    s.lat == null
                        ? 'لم يُحدَّد موضعها على الخريطة بعد: لا نضع نقطة بلا مصدر.'
                        : 'موضع تقريبي: ${s.lat!.toStringAsFixed(3)}، ${s.lng!.toStringAsFixed(3)} (من ويكي بيانات، بانتظار المراجعة)',
                    style: t.bodySmall),
                const SizedBox(height: Space.s8),
                Wrap(children: [for (final r in refs) SourceRefMarker(vol: r.vol, page: r.page, onTap: () => showSourceSheet(context, r))]),
              ]),
            ),
          );
        },
      );
}

class _GeoMap extends StatelessWidget {
  const _GeoMap({required this.map, required this.stations, required this.places, required this.onStation});
  final BaseMap map;
  final List<RouteStation> stations;
  final List<Place> places;
  final ValueChanged<RouteStation> onStation;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<AdultColors>()!;
    final t = Theme.of(context).textTheme;
    final onMap = [
      for (final s in stations)
        if (s.lat != null && map.contains(s.lat!, s.lng!)) s
    ];
    bool nearStation(Place p) => onMap.any((s) => (s.lat! - p.lat!).abs() < .03 && (s.lng! - p.lng!).abs() < .03);
    final refPlaces = [
      for (final p in places)
        if (p.lat != null && map.contains(p.lat!, p.lng!) && !nearStation(p)) p
    ];
    return ClipRRect(
      borderRadius: BorderRadius.circular(Radii.adultMd),
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth, h = w / map.aspect;
        Offset at(double lat, double lng) {
          final f = map.fraction(lat, lng);
          return Offset(f.dx * w, f.dy * h);
        }

        Widget label(Offset p, String text, {bool strong = false}) => Positioned(
              top: p.dy - Space.s12,
              left: p.dx < w * .6 ? p.dx + Space.s16 : null,
              right: p.dx < w * .6 ? null : w - p.dx + Space.s16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: Space.s4),
                decoration: BoxDecoration(color: c.bgSurface.withValues(alpha: .85), borderRadius: BorderRadius.circular(Radii.adultMd)),
                child: Text(text, style: (strong ? t.labelLarge : t.bodySmall)?.copyWith(color: c.textPrimary)),
              ),
            );

        return SizedBox(
          height: h,
          child: InteractiveViewer(
            maxScale: 4,
            child: Stack(children: [
              Positioned.fill(child: Image.asset(map.asset, fit: BoxFit.fill, semanticLabel: 'خريطة تضاريس الحجاز')),
              Positioned.fill(child: CustomPaint(painter: _OrderPainter([for (final s in onMap) at(s.lat!, s.lng!)], c))),
              for (final p in refPlaces) ...[
                Positioned(left: at(p.lat!, p.lng!).dx - 4, top: at(p.lat!, p.lng!).dy - 4, child: _PlaceDot(c: c)),
                label(at(p.lat!, p.lng!), p.name),
              ],
              for (final s in onMap) ...[
                Positioned(
                  left: at(s.lat!, s.lng!).dx - Sizes.touchAdult / 2,
                  top: at(s.lat!, s.lng!).dy - Sizes.touchAdult / 2,
                  child: Semantics(
                    button: true,
                    label: 'المحطة ${s.order}: ${s.names.first}، موضع تقريبي',
                    excludeSemantics: true,
                    child: InkResponse(
                      onTap: () => onStation(s),
                      radius: Sizes.touchAdult / 2,
                      child: SizedBox.square(
                          dimension: Sizes.touchAdult, child: Center(child: _Dot(placed: true, big: s == stations.first || s == stations.last))),
                    ),
                  ),
                ),
                label(at(s.lat!, s.lng!), '${s.order}. ${s.names.first}', strong: true),
              ],
            ]),
          ),
        );
      }),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.placed, required this.big});
  final bool placed, big;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<AdultColors>()!;
    final d = big ? Space.s24 : Space.s16;
    return Container(
      width: d,
      height: d,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: placed ? c.actionPrimary : c.bgSurface,
        border: Border.all(color: big ? c.iconGold : c.actionPrimary, width: 2.5),
      ),
    );
  }
}

class _PlaceDot extends StatelessWidget {
  const _PlaceDot({required this.c});
  final AdultColors c;
  @override
  Widget build(BuildContext context) => Container(
        width: Space.s8,
        height: Space.s8,
        decoration: BoxDecoration(shape: BoxShape.circle, color: c.iconGold, border: Border.all(color: c.bgSurface)),
      );
}

class _Legend extends StatelessWidget {
  const _Legend();
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Text(
      'النقاط الخضراء محطات بمواضع تقريبية من ويكي بيانات، والذهبية أماكن الحدث. الخط المنقّط يصل المحطات بترتيب الكتاب، '
      'وليس مسار الطريق الفعلي. الخريطة: Natural Earth (ملكية عامة).',
      style: t.bodySmall,
    );
  }
}

class _OrderPainter extends CustomPainter {
  _OrderPainter(this.points, this.c);
  final List<Offset> points;
  final AdultColors c;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final paint = Paint()
      ..color = c.layerHisham
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i];
      final len = (b - a).distance;
      for (var d = 0.0; d < len; d += 9) {
        final p = a + (b - a) * (d / len);
        canvas.drawCircle(p, paint.strokeWidth / 2, paint..style = PaintingStyle.fill);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _OrderPainter old) => old.points != points;
}
