// Athar — ThemeData for the two identities. Built only from athar_tokens.dart.
//
// Neutral screens (splash, age picker, settings, parent dashboard, parent lock)
// always use the adult theme, even inside kids mode.
import 'package:flutter/material.dart';

import '../tokens/athar_tokens.dart';

enum Identity { adult, kids }

/// Kids reading level. 'young' (4–6) gets bigger targets and no mandatory text.
enum KidsLevel { young, kids, teen }

abstract final class AppTheme {
  static ThemeData adult(Brightness b) {
    final c = b == Brightness.light ? AdultColors.light : AdultColors.dark;
    final scheme = ColorScheme(
      brightness: b,
      primary: c.actionPrimary,
      onPrimary: c.textOnPrimary,
      secondary: c.textGold,
      onSecondary: c.bgCanvas,
      error: c.layerHisham, // no red alarms: errors are calm and explained in words
      onError: c.bgCanvas,
      surface: c.bgSurface,
      onSurface: c.textPrimary,
      surfaceContainerLowest: c.bgCanvas,
      surfaceContainerLow: c.bgSurface,
      surfaceContainerHighest: c.bgSunken,
      onSurfaceVariant: c.textSecondary,
      outline: c.borderStrong,
      outlineVariant: c.borderSubtle,
    );
    return _base(
      scheme: scheme,
      family: Fonts.adultUi,
      body: AdultType.body,
      radius: Radii.adultMd,
      minTouch: Sizes.touchAdult,
      focus: c.focusRing,
      extensions: [c],
      text: TextTheme(
        displaySmall: TextStyle(fontFamily: Fonts.adultDisplay, fontSize: AdultType.display, fontWeight: FontWeight.w700, height: 1.4),
        headlineSmall: TextStyle(fontFamily: Fonts.adultDisplay, fontSize: AdultType.title, fontWeight: FontWeight.w700, height: 1.4),
        titleMedium: TextStyle(fontSize: AdultType.heading, fontWeight: FontWeight.w600, height: 1.5),
        bodyLarge: TextStyle(fontSize: AdultType.bodyLg, height: LineHeights.reading),
        bodyMedium: TextStyle(fontSize: AdultType.body, height: 1.75),
        labelLarge: TextStyle(fontSize: AdultType.label, fontWeight: FontWeight.w600),
        bodySmall: TextStyle(fontSize: AdultType.caption, color: c.textSecondary),
      ),
    );
  }

  static ThemeData kids(Brightness b, {KidsLevel level = KidsLevel.kids}) {
    final c = b == Brightness.light ? KidsColors.light : KidsColors.dark;
    final dark = b == Brightness.dark;
    final scheme = ColorScheme(
      brightness: b,
      primary: c.surfaceSand,
      onPrimary: dark ? c.textOnSand : c.textOnSurface, // dark ink on sand — white fails contrast
      secondary: c.surfaceSky,
      onSecondary: c.textOnSurface,
      error: c.textSand, // "try again" is gentle sand, never red
      onError: c.bgSurface,
      surface: c.bgSurface,
      onSurface: c.textPrimary,
      surfaceContainerLowest: c.bgCanvas,
      onSurfaceVariant: c.textSecondary,
      outline: c.textSecondary,
    );
    final radius = level == KidsLevel.teen ? Radii.teenMd : (level == KidsLevel.young ? Radii.kidsLg : Radii.kidsMd);
    final touch = level == KidsLevel.young ? Sizes.touchYoung : Sizes.touchKids;
    return _base(
      scheme: scheme,
      family: Fonts.kids,
      body: KidsType.body,
      radius: radius,
      minTouch: touch,
      focus: c.focusRing,
      extensions: [c],
      text: const TextTheme(
        displaySmall: TextStyle(fontSize: KidsType.display, fontWeight: FontWeight.w800, height: 1.3),
        headlineSmall: TextStyle(fontSize: KidsType.title, fontWeight: FontWeight.w800, height: 1.3),
        titleMedium: TextStyle(fontSize: KidsType.heading, fontWeight: FontWeight.w700, height: 1.4),
        bodyLarge: TextStyle(fontSize: KidsType.body, fontWeight: FontWeight.w500, height: LineHeights.reading),
        labelLarge: TextStyle(fontSize: KidsType.button, fontWeight: FontWeight.w800),
        bodySmall: TextStyle(fontSize: KidsType.caption),
      ),
    );
  }

  static ThemeData _base({
    required ColorScheme scheme,
    required String family,
    required double body,
    required double radius,
    required double minTouch,
    required Color focus,
    required List<ThemeExtension<dynamic>> extensions,
    required TextTheme text,
  }) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));
    final minSize = WidgetStatePropertyAll(Size(minTouch, minTouch));
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surfaceContainerLowest,
      fontFamily: family,
      textTheme: text.apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      splashFactory: NoSplash.splashFactory, // pressed states come from the tokens, not ripples
      focusColor: focus,
      extensions: extensions,
      filledButtonTheme: FilledButtonThemeData(style: ButtonStyle(minimumSize: minSize, shape: WidgetStatePropertyAll(shape))),
      outlinedButtonTheme: OutlinedButtonThemeData(style: ButtonStyle(minimumSize: minSize, shape: WidgetStatePropertyAll(shape))),
      textButtonTheme: TextButtonThemeData(style: ButtonStyle(minimumSize: minSize)),
      iconButtonTheme: IconButtonThemeData(style: ButtonStyle(minimumSize: minSize)),
      cardTheme: CardThemeData(shape: shape, elevation: 0, margin: EdgeInsets.zero),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(radius)),
        contentPadding: const EdgeInsets.symmetric(horizontal: Space.s16, vertical: Space.s12),
      ),
    );
  }
}

/// Wrap the app (or a subtree) so text is RTL Arabic with Western digits (123).
class AtharLocale extends StatelessWidget {
  const AtharLocale({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Directionality(textDirection: TextDirection.rtl, child: child);
}
