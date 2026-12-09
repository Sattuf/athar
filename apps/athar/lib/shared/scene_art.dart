import 'dart:math' as math;

import 'package:athar_design_system/athar_design_system.dart';
import 'package:flutter/material.dart';

/// Placeholder scene art drawn in code until IMG-01: places, sky, light and traces only.
/// No human figure, no silhouette, no ridden animal — ever (AGENTS.md rule 1).
/// [scene] is the 0-based scene order of the Hijra (0 door … 6 Madinah); -1 = event hero (the cave at night).
class SceneArt extends StatelessWidget {
  const SceneArt({super.key, required this.scene, this.adult = false, this.label});
  final int scene;
  final bool adult;
  final String? label;

  @override
  Widget build(BuildContext context) => Semantics(
        image: true,
        label: label ?? 'رسم للمكان',
        child: CustomPaint(painter: _ScenePainter(scene, adult ? _Palette.adult() : _Palette.kids()), child: const SizedBox.expand()),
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
  _ScenePainter(this.scene, this.p);
  final int scene;
  final _Palette p;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final isDay = scene == 5 || scene == 6;
    final isDawn = scene == 3 || scene == 4;
    final bg = Paint()..color = isDay ? p.sky : (isDawn ? p.hillFar : p.night);
    canvas.drawRect(Offset.zero & s, bg);
    if (isDawn) {
      canvas.drawRect(Rect.fromLTWH(0, h * .45, w, h * .2), Paint()..color = p.dawn.withValues(alpha: .55));
    }
    if (!isDay) _stars(canvas, s);
    if (!isDay && !isDawn) canvas.drawCircle(Offset(w * .82, h * .22), h * .08, Paint()..color = p.moon);
    if (isDay) canvas.drawCircle(Offset(w * .2, h * .2), h * .09, Paint()..color = p.sand);

    switch (scene) {
      case 0: // a small door in the back wall of a house in Makkah, night
        _ground(canvas, s, p.hillFar, .78);
        final wall = Rect.fromLTWH(w * .2, h * .38, w * .6, h * .42);
        canvas.drawRect(wall, Paint()..color = p.hill);
        canvas.drawRRect(RRect.fromRectAndCorners(Rect.fromLTWH(w * .46, h * .58, w * .1, h * .22), topLeft: Radius.circular(w * .05), topRight: Radius.circular(w * .05)),
            Paint()..color = p.dark);
        canvas.drawRect(Rect.fromLTWH(w * .3, h * .48, w * .06, h * .06), Paint()..color = p.moon.withValues(alpha: .7));
      case 3: // the coast road at dawn, camel-pad traces heading north
        _ground(canvas, s, p.sky.withValues(alpha: .6), .62);
        _ground(canvas, s, p.sand, .72);
        _traces(canvas, s, hooves: false);
      case 4: // Surāqa: hoof marks sunk in sand, dust rising — the rider is never drawn
        _ground(canvas, s, p.sand, .6);
        _traces(canvas, s, hooves: true);
        final dust = Paint()..color = p.sand.withValues(alpha: .5);
        for (var i = 0; i < 5; i++) {
          canvas.drawCircle(Offset(w * (.55 + i * .06), h * (.52 - i * .04)), h * (.05 + i * .01), dust);
        }
      case 5: // Qubāʾ: a palm and its shade at mid-morning, black lava field
        _ground(canvas, s, p.dark, .74);
        _ground(canvas, s, p.sand, .8);
        _palm(canvas, Offset(w * .62, h * .8), h * .55);
        canvas.drawOval(Rect.fromLTWH(w * .5, h * .8, w * .3, h * .05), Paint()..color = p.dark.withValues(alpha: .35));
      case 6: // Madinah: the mosque's arbour of palm trunks — no she-camel is drawn
        _ground(canvas, s, p.sand, .76);
        final trunk = Paint()..color = p.dark;
        for (var i = 0; i < 5; i++) {
          canvas.drawRect(Rect.fromLTWH(w * (.22 + i * .14), h * .48, w * .025, h * .3), trunk);
        }
        canvas.drawRect(Rect.fromLTWH(w * .18, h * .44, w * .62, h * .05), Paint()..color = p.palm);
        _palm(canvas, Offset(w * .1, h * .78), h * .4);
      default: // 1, 2 and the hero: the mouth of a cave in a mountain (Thawr), night; 2 adds the hanging food bag and sheep traces
        final far = Path()
          ..moveTo(0, h)
          ..lineTo(0, h * .7)
          ..lineTo(w * .3, h * .45)
          ..lineTo(w * .55, h * .62)
          ..lineTo(w * .75, h * .38)
          ..lineTo(w, h * .55)
          ..lineTo(w, h)
          ..close();
        canvas.drawPath(far, Paint()..color = p.hill);
        canvas.drawOval(Rect.fromCenter(center: Offset(w * .58, h * .66), width: w * .12, height: h * .12), Paint()..color = p.dark);
        if (scene == 2) {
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

  void _stars(Canvas c, Size s) {
    final r = math.Random(scene + 7);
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
  bool shouldRepaint(covariant _ScenePainter old) => old.scene != scene;
}

/// The picture at the top of an event: its drawn place when the event has drawn scenes, else its title in
/// calligraphy on a plain band. Never a person (rule 1).
class EventBanner extends StatelessWidget {
  const EventBanner({super.key, required this.title, required this.drawn, this.label});
  final String title;
  final bool drawn;
  final String? label;

  @override
  Widget build(BuildContext context) {
    if (drawn) return SceneArt(scene: -1, adult: true, label: label);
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
