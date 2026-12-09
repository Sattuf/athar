import 'dart:math' as math;

import 'package:athar_design_system/athar_design_system.dart';
import 'package:flutter/material.dart';

/// Placeholder scene art drawn in code until IMG-01: places, sky, light and traces only.
/// No human figure, no silhouette, no animal — ever (AGENTS.md rule 1).
/// [art] is the scene's drawn place from the pack (schema v2; kinds listed in tools/validate_content.py ART_KINDS).
/// Packs without it fall back to the Hijra's seven scenes by [scene] order; -1 = the cave at night.
class SceneArt extends StatelessWidget {
  const SceneArt({super.key, this.art, this.scene = -1, this.adult = false, this.label});
  final String? art;
  final int scene;
  final bool adult;
  final String? label;

  static const _hijra = ['door', 'cave', 'cave-bag', 'coast', 'hooves', 'palm', 'arbour'];
  static String kindOf(String? art, int scene) => art ?? (scene >= 0 && scene < _hijra.length ? _hijra[scene] : 'cave');

  @override
  Widget build(BuildContext context) => Semantics(
        image: true,
        label: label ?? 'رسم للمكان',
        child: CustomPaint(painter: _ScenePainter(kindOf(art, scene), adult ? _Palette.adult() : _Palette.kids()), child: const SizedBox.expand()),
      );
}

final class _Palette {
  _Palette({required this.night, required this.sky, required this.dawn, required this.sand, required this.hill, required this.hillFar,
      required this.palm, required this.moon, required this.star, required this.dark, required this.frame});
  factory _Palette.kids() {
    const k = KidsColors.light;
    return _Palette(night: KidsColors.dark.bgCanvas, sky: k.surfaceSky, dawn: k.surfaceSunset, sand: k.surfaceSand, hill: k.surfaceRaised,
        hillFar: k.surfaceNight, palm: k.surfacePalm, moon: k.surfaceSand, star: k.bgCanvas, dark: k.textOnSand, frame: null);
  }
  factory _Palette.adult() {
    const a = AdultColors.light, d = AdultColors.dark;
    return _Palette(night: d.bgCanvas, sky: d.bgSurface, dawn: a.decorGold, sand: a.bgSunken, hill: a.actionPrimary,
        hillFar: d.borderSubtle, palm: a.actionPrimary, moon: d.iconGold, star: a.bgCanvas, dark: d.bgSunken, frame: a.decorGold);
  }
  final Color night, sky, dawn, sand, hill, hillFar, palm, moon, star, dark;
  final Color? frame;
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.kind, this.p);
  final String kind;
  final _Palette p;

  static const _day = {'palm', 'arbour', 'kaaba', 'build', 'stone', 'tents', 'cell', 'sea', 'hall', 'garden', 'wells', 'trench'};
  static const _dawn = {'coast', 'hooves', 'roof'};

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final isDay = _day.contains(kind);
    final isDawn = _dawn.contains(kind);
    canvas.drawRect(Offset.zero & s, Paint()..color = isDay ? p.sky : (isDawn ? p.hillFar : p.night));
    if (isDawn) canvas.drawRect(Rect.fromLTWH(0, h * .45, w, h * .2), Paint()..color = p.dawn.withValues(alpha: .55));
    if (!isDay) _stars(canvas, s);
    if (!isDay && !isDawn) canvas.drawCircle(Offset(w * .82, h * .22), h * .08, Paint()..color = p.moon);
    if (isDay && kind != 'hall') canvas.drawCircle(Offset(w * .2, h * .2), h * .09, Paint()..color = p.sand);
    final dark = Paint()..color = p.dark;

    switch (kind) {
      case 'door': // a small door in the back wall of a house in Makkah, night
        _ground(canvas, s, p.hillFar, .78);
        canvas.drawRect(Rect.fromLTWH(w * .2, h * .38, w * .6, h * .42), Paint()..color = p.hill);
        canvas.drawRRect(RRect.fromRectAndCorners(Rect.fromLTWH(w * .46, h * .58, w * .1, h * .22), topLeft: Radius.circular(w * .05), topRight: Radius.circular(w * .05)), dark);
        canvas.drawRect(Rect.fromLTWH(w * .3, h * .48, w * .06, h * .06), Paint()..color = p.moon.withValues(alpha: .7));
      case 'coast': // a road at dawn, camel-pad traces heading away
        _ground(canvas, s, p.sky.withValues(alpha: .6), .62);
        _ground(canvas, s, p.sand, .72);
        _traces(canvas, s, hooves: false);
      case 'hooves': // hoof marks sunk in sand, dust rising — the rider is never drawn
        _ground(canvas, s, p.sand, .6);
        _traces(canvas, s, hooves: true);
        final dust = Paint()..color = p.sand.withValues(alpha: .5);
        for (var i = 0; i < 5; i++) {
          canvas.drawCircle(Offset(w * (.55 + i * .06), h * (.52 - i * .04)), h * (.05 + i * .01), dust);
        }
      case 'palm': // a palm and its shade at mid-morning, black lava field
        _ground(canvas, s, p.dark, .74);
        _ground(canvas, s, p.sand, .8);
        _palm(canvas, Offset(w * .62, h * .8), h * .55);
        canvas.drawOval(Rect.fromLTWH(w * .5, h * .8, w * .3, h * .05), Paint()..color = p.dark.withValues(alpha: .35));
      case 'arbour': // the mosque's arbour of palm trunks
        _ground(canvas, s, p.sand, .76);
        for (var i = 0; i < 5; i++) {
          canvas.drawRect(Rect.fromLTWH(w * (.22 + i * .14), h * .48, w * .025, h * .3), dark);
        }
        canvas.drawRect(Rect.fromLTWH(w * .18, h * .44, w * .62, h * .05), Paint()..color = p.palm);
        _palm(canvas, Offset(w * .1, h * .78), h * .4);
      case 'kaaba' || 'build': // the Kaaba among Makkah's hills; 'build': half-raised walls and heaps of stones
        _hills(canvas, s, p.hillFar, .55);
        _ground(canvas, s, p.sand, .78);
        final built = kind == 'kaaba';
        final top = built ? h * .36 : h * .56;
        canvas.drawRect(Rect.fromLTRB(w * .38, top, w * .62, h * .8), dark);
        if (built) {
          canvas.drawRect(Rect.fromLTRB(w * .38, h * .44, w * .62, h * .48), Paint()..color = p.moon);
          canvas.drawRect(Rect.fromLTRB(w * .53, h * .62, w * .58, h * .74), Paint()..color = p.moon.withValues(alpha: .8));
        } else {
          final stone = Paint()..color = p.hill;
          for (var i = 0; i < 6; i++) {
            canvas.drawOval(Rect.fromCenter(center: Offset(w * (.14 + (i % 3) * .05), h * (.84 - (i ~/ 3) * .04)), width: w * .05, height: h * .045), stone);
            canvas.drawOval(Rect.fromCenter(center: Offset(w * (.76 + (i % 3) * .05), h * (.86 - (i ~/ 3) * .04)), width: w * .05, height: h * .045), stone);
          }
        }
      case 'stone': // a cloth spread out, the stone in its middle, its four corners pulled outward
        _ground(canvas, s, p.sand, .62);
        final cloth = Rect.fromLTRB(w * .3, h * .62, w * .7, h * .86);
        canvas.drawRect(cloth, Paint()..color = p.star);
        final cord = Paint()
          ..color = p.dark.withValues(alpha: .6)
          ..strokeWidth = 2;
        for (final (a, b) in [(cloth.topLeft, const Offset(-1, -1)), (cloth.topRight, const Offset(1, -1)), (cloth.bottomLeft, const Offset(-1, 1)), (cloth.bottomRight, const Offset(1, 1))]) {
          canvas.drawLine(a, a + b * h * .1, cord);
        }
        canvas.drawOval(Rect.fromCenter(center: cloth.center, width: w * .1, height: h * .09), dark);
      case 'tents': // tents in the open country, small hoof-prints of grazing flocks
        _hills(canvas, s, p.hillFar, .6);
        _ground(canvas, s, p.sand, .72);
        for (final (x, sz) in [(.22, .16), (.45, .2), (.7, .14)]) {
          final base = h * .82;
          canvas.drawPath(Path()
            ..moveTo(w * (x - sz / 2), base)
            ..lineTo(w * x, base - h * sz * 1.4)
            ..lineTo(w * (x + sz / 2), base)
            ..close(), Paint()..color = x == .45 ? p.dark : p.hill);
        }
        for (var i = 0; i < 8; i++) {
          canvas.drawCircle(Offset(w * (.1 + i * .1), h * (.92 + (i.isEven ? 0 : .02))), h * .008, Paint()..color = p.dark.withValues(alpha: .5));
        }
      case 'cell': // a stone hermit's cell by a tree at Busra
        _ground(canvas, s, p.sand, .78);
        canvas.drawRect(Rect.fromLTRB(w * .5, h * .34, w * .66, h * .8), Paint()..color = p.hill);
        canvas.drawRect(Rect.fromLTRB(w * .56, h * .42, w * .6, h * .48), dark);
        canvas.drawLine(Offset(w * .3, h * .8), Offset(w * .3, h * .55), Paint()
          ..color = p.dark
          ..strokeWidth = w * .02);
        canvas.drawCircle(Offset(w * .3, h * .48), h * .14, Paint()..color = p.palm);
      case 'sea': // the sea and one sailing boat
        canvas.drawRect(Rect.fromLTWH(0, h * .62, w, h * .38), Paint()..color = p.hillFar);
        final wave = Paint()
          ..color = p.star.withValues(alpha: .6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2;
        for (var i = 0; i < 4; i++) {
          canvas.drawArc(Rect.fromLTWH(w * (.08 + i * .22), h * (.78 + (i.isEven ? 0 : .06)), w * .1, h * .05), math.pi, math.pi, false, wave);
        }
        canvas.drawPath(Path()
          ..moveTo(w * .4, h * .62)
          ..lineTo(w * .64, h * .62)
          ..lineTo(w * .6, h * .7)
          ..lineTo(w * .44, h * .7)
          ..close(), dark);
        canvas.drawLine(Offset(w * .52, h * .62), Offset(w * .52, h * .3), Paint()
          ..color = p.dark
          ..strokeWidth = 3);
        canvas.drawPath(Path()
          ..moveTo(w * .53, h * .32)
          ..lineTo(w * .53, h * .58)
          ..lineTo(w * .66, h * .58)
          ..close(), Paint()..color = p.sand);
      case 'hall': // a king's hall: arches and curtains
        canvas.drawRect(Rect.fromLTWH(0, h * .82, w, h * .18), Paint()..color = p.sand);
        canvas.drawRect(Rect.fromLTWH(0, h * .18, w, h * .64), Paint()..color = p.hill);
        for (var i = 0; i < 3; i++) {
          final r = Rect.fromLTWH(w * (.16 + i * .26), h * .36, w * .16, h * .46);
          canvas.drawRRect(RRect.fromRectAndCorners(r, topLeft: Radius.circular(w * .08), topRight: Radius.circular(w * .08)), Paint()..color = p.sky);
          canvas.drawRect(Rect.fromLTWH(r.left, r.top + h * .08, w * .03, r.height - h * .08), Paint()..color = p.dawn.withValues(alpha: .8));
        }
      case 'garden': // a walled garden, a grapevine and its shade
        _ground(canvas, s, p.palm.withValues(alpha: .45), .74);
        canvas.drawRect(Rect.fromLTRB(0, h * .66, w * .3, h * .76), Paint()..color = p.hill);
        canvas.drawRect(Rect.fromLTRB(w * .7, h * .66, w, h * .76), Paint()..color = p.hill);
        canvas.drawLine(Offset(w * .5, h * .82), Offset(w * .5, h * .5), Paint()
          ..color = p.dark
          ..strokeWidth = w * .015);
        canvas.drawRect(Rect.fromLTRB(w * .3, h * .46, w * .7, h * .5), dark);
        final leaf = Paint()..color = p.palm;
        for (var i = 0; i < 7; i++) {
          canvas.drawCircle(Offset(w * (.32 + i * .06), h * (.44 + (i.isEven ? 0 : .02))), h * .05, leaf);
        }
        for (final x in [.38, .52, .62]) {
          for (var j = 0; j < 3; j++) {
            canvas.drawCircle(Offset(w * x + (j - 1) * h * .015, h * (.53 + j * .025)), h * .012, dark);
          }
        }
        canvas.drawOval(Rect.fromLTWH(w * .3, h * .82, w * .4, h * .05), Paint()..color = p.dark.withValues(alpha: .3));
      case 'roof': // flat roofs of Madinah at dawn, one bright star
        for (var i = 0; i < 5; i++) {
          final x = w * (.04 + i * .19), top = h * (.5 + (i.isEven ? 0 : .08));
          canvas.drawRect(Rect.fromLTRB(x, top, x + w * .17, h), Paint()..color = i == 2 ? p.hill : p.dark);
        }
        canvas.drawCircle(Offset(w * .5, h * .2), h * .03, Paint()..color = p.moon);
      case 'wells': // wells among sand dunes
        _ground(canvas, s, p.sand.withValues(alpha: .7), .66);
        _ground(canvas, s, p.sand, .76);
        for (final x in [.25, .5, .75]) {
          final r = Rect.fromCenter(center: Offset(w * x, h * .84), width: w * .12, height: h * .07);
          canvas.drawOval(r, Paint()..color = p.hill);
          canvas.drawOval(r.deflate(h * .015), dark);
        }
      case 'trench': // a long trench dug before the city, heaps of earth beside it
        _ground(canvas, s, p.sand, .66);
        canvas.drawPath(Path()
          ..moveTo(0, h * .8)
          ..quadraticBezierTo(w * .5, h * .74, w, h * .8)
          ..lineTo(w, h * .86)
          ..quadraticBezierTo(w * .5, h * .8, 0, h * .86)
          ..close(), dark);
        for (var i = 0; i < 5; i++) {
          canvas.drawOval(Rect.fromLTWH(w * (.04 + i * .2), h * .68, w * .14, h * .08), Paint()..color = p.hill);
        }
        _palm(canvas, Offset(w * .86, h * .66), h * .3);
      case 'wind': // a cold night wind over overturned tents
        _ground(canvas, s, p.hillFar, .76);
        for (final x in [.25, .6]) {
          canvas.drawPath(Path()
            ..moveTo(w * (x - .08), h * .86)
            ..lineTo(w * (x + .12), h * .74)
            ..lineTo(w * (x + .1), h * .88)
            ..close(), Paint()..color = p.hill);
        }
        final gust = Paint()
          ..color = p.star.withValues(alpha: .7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 4; i++) {
          final y = h * (.36 + i * .08);
          canvas.drawPath(Path()
            ..moveTo(w * .1, y)
            ..quadraticBezierTo(w * .5, y - h * .06, w * .9, y), gust);
        }
      default: // 'cave', 'cave-bag', 'cave-light': the mouth of a cave in a mountain at night
        _hills(canvas, s, p.hill, .45);
        canvas.drawOval(Rect.fromCenter(center: Offset(w * .58, h * .66), width: w * .12, height: h * .12), dark);
        if (kind == 'cave-light') {
          final ray = Paint()..color = p.moon.withValues(alpha: .35);
          canvas.drawPath(Path()
            ..moveTo(w * .55, h * .62)
            ..lineTo(w * .4, h * .1)
            ..lineTo(w * .7, h * .1)
            ..lineTo(w * .61, h * .62)
            ..close(), ray);
          canvas.drawOval(Rect.fromCenter(center: Offset(w * .58, h * .66), width: w * .07, height: h * .07), Paint()..color = p.moon);
        }
        if (kind == 'cave-bag') {
          _ground(canvas, s, p.sand, .86);
          for (var i = 0; i < 6; i++) {
            canvas.drawOval(Rect.fromLTWH(w * (.12 + i * .12), h * (.9 + (i.isEven ? 0 : .03)), w * .03, h * .02), Paint()..color = p.dark.withValues(alpha: .5));
          }
          final rope = Paint()
            ..color = p.moon
            ..strokeWidth = 2;
          canvas.drawLine(Offset(w * .34, h * .5), Offset(w * .34, h * .62), rope);
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * .31, h * .62, w * .06, h * .07), const Radius.circular(4)), Paint()..color = p.moon);
        }
    }
    final frame = p.frame;
    if (frame != null) {
      canvas.drawRect(
          Rect.fromLTWH(Space.s12, Space.s12, w - Space.s24, h - Space.s24),
          Paint()
            ..color = frame
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1);
    }
  }

  void _hills(Canvas c, Size s, Color color, double top) {
    final w = s.width, h = s.height;
    c.drawPath(
        Path()
          ..moveTo(0, h)
          ..lineTo(0, h * (top + .25))
          ..lineTo(w * .3, h * top)
          ..lineTo(w * .55, h * (top + .17))
          ..lineTo(w * .75, h * (top - .07))
          ..lineTo(w, h * (top + .1))
          ..lineTo(w, h)
          ..close(),
        Paint()..color = color);
  }

  void _stars(Canvas c, Size s) {
    final r = math.Random(kind.codeUnits.fold<int>(7, (a, b) => a + b));
    final paint = Paint()..color = p.star;
    for (var i = 0; i < 14; i++) {
      c.drawCircle(Offset(r.nextDouble() * s.width, r.nextDouble() * s.height * .4), 1 + r.nextDouble() * 1.5, paint);
    }
  }

  void _ground(Canvas c, Size s, Color color, double top) {
    final path = Path()
      ..moveTo(0, s.height)
      ..lineTo(0, s.height * top)
      ..quadraticBezierTo(s.width * .5, s.height * (top - .08), s.width, s.height * top)
      ..lineTo(s.width, s.height)
      ..close();
    c.drawPath(path, Paint()..color = color);
  }

  void _traces(Canvas c, Size s, {required bool hooves}) {
    final paint = Paint()..color = p.dark.withValues(alpha: .55);
    for (var i = 0; i < 7; i++) {
      final t = i / 6;
      final x = s.width * (.15 + t * .6), y = s.height * (.95 - t * .25);
      final r = s.height * (.035 - t * .015);
      if (hooves) {
        c.drawArc(Rect.fromCircle(center: Offset(x, y), radius: r), math.pi, math.pi, false, paint..strokeWidth = 3..style = PaintingStyle.stroke);
      } else {
        c.drawOval(Rect.fromCenter(center: Offset(x + (i.isEven ? r : -r), y), width: r * 1.6, height: r), paint..style = PaintingStyle.fill);
      }
    }
  }

  void _palm(Canvas c, Offset base, double height) {
    final trunk = Paint()
      ..color = p.dark
      ..strokeWidth = height * .06
      ..strokeCap = StrokeCap.round;
    final top = base.translate(height * .08, -height);
    c.drawLine(base, top, trunk);
    final leaf = Paint()..color = p.palm;
    for (var i = 0; i < 6; i++) {
      final a = -math.pi + i * math.pi / 5;
      final tip = top + Offset(math.cos(a), math.sin(a) * .6 + .25) * height * .4;
      final path = Path()
        ..moveTo(top.dx, top.dy)
        ..quadraticBezierTo((top.dx + tip.dx) / 2, top.dy - height * .12, tip.dx, tip.dy)
        ..quadraticBezierTo((top.dx + tip.dx) / 2, top.dy - height * .02, top.dx, top.dy);
      c.drawPath(path, leaf);
    }
  }

  @override
  bool shouldRepaint(covariant _ScenePainter old) => old.kind != kind;
}

/// The picture at the top of an event: the drawn place of its first scene when it has one, else its title in
/// calligraphy on a plain band. Never a person (rule 1).
class EventBanner extends StatelessWidget {
  const EventBanner({super.key, required this.title, this.art, this.label});
  final String title;
  /// The drawn place of the event's first scene, or null when it has none (then: calligraphy).
  final String? art;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final art = this.art;
    if (art != null) return SceneArt(art: art, adult: true, label: label);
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
