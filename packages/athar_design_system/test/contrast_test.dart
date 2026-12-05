// Fails the build if any text/background pair used by the design drops below WCAG AA.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:athar_design_system/athar_design_system.dart';

double ratio(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  for (final (name, c) in [('adult light', AdultColors.light), ('adult dark', AdultColors.dark)]) {
    group(name, () {
      final pairs = <String, (Color, Color, double)>{
        'text/primary on canvas': (c.textPrimary, c.bgCanvas, 4.5),
        'text/secondary on surface': (c.textSecondary, c.bgSurface, 4.5),
        'text/disabled on surface': (c.textDisabled, c.bgSurface, 4.5),
        'text/gold on canvas': (c.textGold, c.bgCanvas, 4.5),
        'on-primary on primary': (c.textOnPrimary, c.actionPrimary, 4.5),
        'on-primary on pressed': (c.textOnPrimary, c.actionPrimaryPressed, 4.5),
        'layer/ishaq on surface': (c.layerIshaq, c.bgSurface, 4.5),
        'layer/hisham on surface': (c.layerHisham, c.bgSurface, 4.5),
        'layer/poetry on surface': (c.layerPoetry, c.bgSurface, 4.5),
        'layer/aqwal on surface': (c.layerAqwal, c.bgSurface, 4.5),
        'icon/gold on canvas (3:1)': (c.iconGold, c.bgCanvas, 3.0),
      };
      pairs.forEach((k, v) => test(k, () => expect(ratio(v.$1, v.$2), greaterThanOrEqualTo(v.$3))));
    });
  }
  group('kids light', () {
    const c = KidsColors.light;
    for (final s in [c.surfaceSky, c.surfaceSand, c.surfacePalm, c.surfaceSunset]) {
      test('ink on $s', () => expect(ratio(c.textOnSurface, s), greaterThanOrEqualTo(4.5)));
    }
    for (final t in [c.textSky, c.textSand, c.textPalm, c.textSunset, c.textPrimary, c.textSecondary]) {
      test('$t on canvas', () => expect(ratio(t, c.bgCanvas), greaterThanOrEqualTo(4.5)));
    }
    test('white on night', () => expect(ratio(c.textOnNight, c.surfaceNight), greaterThanOrEqualTo(4.5)));
  });
}
