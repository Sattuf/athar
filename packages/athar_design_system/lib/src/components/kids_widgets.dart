import 'package:flutter/material.dart';

import '../tokens/athar_tokens.dart';

/// Surface families of the kids identity. Text on every one of them is dark ink (white fails contrast on palm/sunset).
enum KidsTone { sand, sky, palm, sunset }

extension on KidsColors {
  (Color, Color) tone(KidsTone t) => switch (t) {
        KidsTone.sand => (surfaceSand, shadowSand),
        KidsTone.sky => (surfaceSky, shadowSky),
        KidsTone.palm => (surfacePalm, shadowPalm),
        KidsTone.sunset => (surfaceSunset, shadowSunset),
      };
}

/// Puffy kids button: a solid shadow under the face; pressed drops the face onto it. Board 09.
class KidsButton extends StatefulWidget {
  const KidsButton({super.key, required this.label, required this.onPressed, this.icon, this.tone = KidsTone.sand, this.height, this.vertical = false});
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final KidsTone tone;
  final double? height;
  final bool vertical;

  @override
  State<KidsButton> createState() => _KidsButtonState();
}

class _KidsButtonState extends State<KidsButton> {
  bool _down = false;
  static const _drop = Space.s8 - 2; // 6 px, as specified on board 09

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<KidsColors>()!;
    final enabled = widget.onPressed != null;
    final (face, shadow) = enabled ? c.tone(widget.tone) : (c.surfaceDisabled, c.surfaceDisabled);
    final radius = BorderRadius.circular(Radii.kidsMd);
    final minH = Theme.of(context).filledButtonTheme.style?.minimumSize?.resolve({})?.height ?? Sizes.touchKids;
    final text = Text(widget.label,
        textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: c.textOnSand));
    final icon = widget.icon == null ? null : Icon(enabled ? widget.icon : Icons.lock_outline, color: c.textOnSand, size: Sizes.iconGrid * 1.5);
    final content = widget.vertical
        ? Column(mainAxisSize: MainAxisSize.min, children: [if (icon != null) icon, const SizedBox(height: Space.s8), text])
        : Row(mainAxisSize: MainAxisSize.min, children: [if (icon != null) ...[icon, const SizedBox(width: Space.s12)], Flexible(child: text)]);
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTap: widget.onPressed,
        child: FocusableActionDetector(
          enabled: enabled,
          actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onPressed?.call())},
          child: Container(
            constraints: BoxConstraints(minHeight: (widget.height ?? minH) + _drop),
            decoration: BoxDecoration(color: shadow, borderRadius: radius),
            padding: EdgeInsets.only(top: _down ? _drop : 0, bottom: _down ? 0 : _drop),
            child: AnimatedContainer(
              duration: Motion.of(context, Motion.kidsShort ~/ 3),
              constraints: BoxConstraints(minHeight: widget.height ?? minH),
              decoration: BoxDecoration(color: face, borderRadius: radius),
              padding: const EdgeInsets.symmetric(horizontal: Space.s24, vertical: Space.s16),
              alignment: Alignment.center,
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}

/// N segments: done (palm), current (sand), todo (disabled). Reads as "x of n" for screen readers.
class SegmentedProgress extends StatelessWidget {
  const SegmentedProgress({super.key, required this.total, required this.done, this.label});
  final int total;
  final int done;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<KidsColors>()!;
    return Semantics(
      label: label ?? '$done من $total',
      child: Row(children: [
        for (var i = 0; i < total; i++) ...[
          if (i > 0) const SizedBox(width: Space.s8),
          Expanded(
            child: Container(
              height: Space.s12 * 2,
              decoration: BoxDecoration(
                color: i < done ? c.surfacePalm : (i == done ? c.surfaceSand : c.surfaceDisabled),
                borderRadius: BorderRadius.circular(Radii.pill),
              ),
            ),
          ),
        ],
      ]),
    );
  }
}

/// 0–3 stars. Stars never mirror in RTL.
class StarsRow extends StatelessWidget {
  const StarsRow({super.key, required this.stars, this.size = Sizes.iconGrid});
  final int stars;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<KidsColors>()!;
    return Semantics(
      label: '$stars من 3 نجوم',
      excludeSemantics: true,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < 3; i++) Icon(i < stars ? Icons.star_rounded : Icons.star_outline_rounded, size: size, color: c.textSand),
      ]),
    );
  }
}

/// The guide «سَهْم» — a small falcon, outside the time of the events. Never appears inside story scenes.
/// Placeholder vector until DS-06 delivers the final character.
class GuideSahm extends StatelessWidget {
  const GuideSahm({super.key, this.size = Space.s64 * 1.5, this.mood = GuideMood.happy});
  final double size;
  final GuideMood mood;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<KidsColors>() ?? KidsColors.light;
    return Semantics(
      label: 'سَهْم، المرشد',
      image: true,
      child: CustomPaint(size: Size.square(size), painter: _FalconPainter(c, mood)),
    );
  }
}

enum GuideMood { happy, pointing, celebrate }

class _FalconPainter extends CustomPainter {
  _FalconPainter(this.c, this.mood);
  final KidsColors c;
  final GuideMood mood;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final body = Paint()..color = c.shadowSand;
    final belly = Paint()..color = c.surfaceSand;
    final ink = Paint()..color = c.textOnSand;
    final beak = Paint()..color = c.textSand;
    final lift = mood == GuideMood.celebrate ? -0.18 : 0.0;
    // wings
    final wingL = Path()
      ..moveTo(w * .30, h * .45)
      ..quadraticBezierTo(w * .02, h * (.40 + lift), w * .08, h * (.78 + lift))
      ..quadraticBezierTo(w * .22, h * .70, w * .34, h * .72)
      ..close();
    final wingR = Path()
      ..moveTo(w * .70, h * .45)
      ..quadraticBezierTo(w * .98, h * (.40 + lift), w * .92, h * (.78 + lift))
      ..quadraticBezierTo(w * .78, h * .70, w * .66, h * .72)
      ..close();
    canvas
      ..drawPath(wingL, body)
      ..drawPath(wingR, body)
      ..drawOval(Rect.fromLTWH(w * .28, h * .30, w * .44, h * .58), body)
      ..drawOval(Rect.fromLTWH(w * .36, h * .48, w * .28, h * .36), belly)
      ..drawCircle(Offset(w * .5, h * .28), w * .19, body)
      ..drawCircle(Offset(w * .43, h * .26), w * .055, belly)
      ..drawCircle(Offset(w * .57, h * .26), w * .055, belly)
      ..drawCircle(Offset(w * .43, h * .26), w * .03, ink)
      ..drawCircle(Offset(w * .57, h * .26), w * .03, ink);
    final b = Path()
      ..moveTo(w * .46, h * .33)
      ..lineTo(w * .54, h * .33)
      ..lineTo(w * .5, h * .41)
      ..close();
    canvas.drawPath(b, beak);
    if (mood == GuideMood.pointing) {
      canvas.drawLine(Offset(w * .70, h * .55), Offset(w * .96, h * .42), ink..strokeWidth = w * .03);
    }
  }

  @override
  bool shouldRepaint(covariant _FalconPainter old) => old.mood != mood || old.c != c;
}

/// Calm notice (empty / offline / pending review). Dashed border, never red. Board 08.
class CalmNotice extends StatelessWidget {
  const CalmNotice({super.key, required this.title, this.body, this.icon = Icons.info_outline});
  final String title;
  final String? body;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(Space.s16),
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outline),
        borderRadius: BorderRadius.circular(Radii.adultMd * 1.5),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: scheme.onSurfaceVariant),
        const SizedBox(width: Space.s12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            if (body != null) ...[const SizedBox(height: Space.s4), Text(body!, style: t.bodySmall)],
          ]),
        ),
      ]),
    );
  }
}
