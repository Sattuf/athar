// GENERATED from tokens.json — do not edit by hand. Athar design tokens.
// Source: design/tokens.json. Regenerate: python3 tools/gen_flutter_tokens.py
import 'package:flutter/material.dart';

/// Color roles for the adult identity. Same names in light and dark.
@immutable
class AdultColors extends ThemeExtension<AdultColors> {
  const AdultColors({required this.actionPrimary, required this.actionPrimaryHover, required this.actionPrimaryPressed, required this.bgCanvas, required this.bgSunken, required this.bgSurface, required this.borderStrong, required this.borderSubtle, required this.decorGold, required this.focusRing, required this.iconGold, required this.layerAqwal, required this.layerHisham, required this.layerIshaq, required this.layerPoetry, required this.textDisabled, required this.textGold, required this.textOnPrimary, required this.textPrimary, required this.textSecondary});
  final Color actionPrimary; // action/primary
  final Color actionPrimaryHover; // action/primary-hover
  final Color actionPrimaryPressed; // action/primary-pressed
  final Color bgCanvas; // bg/canvas
  final Color bgSunken; // bg/sunken
  final Color bgSurface; // bg/surface
  final Color borderStrong; // border/strong
  final Color borderSubtle; // border/subtle
  final Color decorGold; // decor/gold
  final Color focusRing; // focus/ring
  final Color iconGold; // icon/gold
  final Color layerAqwal; // layer/aqwal
  final Color layerHisham; // layer/hisham
  final Color layerIshaq; // layer/ishaq
  final Color layerPoetry; // layer/poetry
  final Color textDisabled; // text/disabled
  final Color textGold; // text/gold
  final Color textOnPrimary; // text/on-primary
  final Color textPrimary; // text/primary
  final Color textSecondary; // text/secondary

  static const light = AdultColors(actionPrimary: Color(0xFF3E6B4F), actionPrimaryHover: Color(0xFF355C44), actionPrimaryPressed: Color(0xFF2C4D39), bgCanvas: Color(0xFFF6F1E7), bgSunken: Color(0xFFEFE9DC), bgSurface: Color(0xFFFFFDF8), borderStrong: Color(0xFFB9AE98), borderSubtle: Color(0xFFD9CFBC), decorGold: Color(0xFFB08D57), focusRing: Color(0xFF1F2A2E), iconGold: Color(0xFF9A7A45), layerAqwal: Color(0xFF404A4D), layerHisham: Color(0xFF7A5C2E), layerIshaq: Color(0xFF3E6B4F), layerPoetry: Color(0xFF4B5A7A), textDisabled: Color(0xFF5F666A), textGold: Color(0xFF7A5C2E), textOnPrimary: Color(0xFFFFFFFF), textPrimary: Color(0xFF1F2A2E), textSecondary: Color(0xFF5A6366));

  static const dark = AdultColors(actionPrimary: Color(0xFF8DBC9B), actionPrimaryHover: Color(0xFF9CC8A9), actionPrimaryPressed: Color(0xFF7AAA88), bgCanvas: Color(0xFF131B21), bgSunken: Color(0xFF0E1418), bgSurface: Color(0xFF1B252E), borderStrong: Color(0xFF4A5966), borderSubtle: Color(0xFF2E3B46), decorGold: Color(0xFF8C7448), focusRing: Color(0xFFECE4D3), iconGold: Color(0xFFC9A86E), layerAqwal: Color(0xFFB8B2A4), layerHisham: Color(0xFFC9A86E), layerIshaq: Color(0xFF8DBC9B), layerPoetry: Color(0xFFA9B6D6), textDisabled: Color(0xFF8C8576), textGold: Color(0xFFC9A86E), textOnPrimary: Color(0xFF131B21), textPrimary: Color(0xFFECE4D3), textSecondary: Color(0xFFA8A08F));

  @override
  AdultColors copyWith() => this;

  @override
  AdultColors lerp(ThemeExtension<AdultColors>? other, double t) {
    if (other is! AdultColors) return this;
    return AdultColors(actionPrimary: Color.lerp(actionPrimary, other.actionPrimary, t)!, actionPrimaryHover: Color.lerp(actionPrimaryHover, other.actionPrimaryHover, t)!, actionPrimaryPressed: Color.lerp(actionPrimaryPressed, other.actionPrimaryPressed, t)!, bgCanvas: Color.lerp(bgCanvas, other.bgCanvas, t)!, bgSunken: Color.lerp(bgSunken, other.bgSunken, t)!, bgSurface: Color.lerp(bgSurface, other.bgSurface, t)!, borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!, borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!, decorGold: Color.lerp(decorGold, other.decorGold, t)!, focusRing: Color.lerp(focusRing, other.focusRing, t)!, iconGold: Color.lerp(iconGold, other.iconGold, t)!, layerAqwal: Color.lerp(layerAqwal, other.layerAqwal, t)!, layerHisham: Color.lerp(layerHisham, other.layerHisham, t)!, layerIshaq: Color.lerp(layerIshaq, other.layerIshaq, t)!, layerPoetry: Color.lerp(layerPoetry, other.layerPoetry, t)!, textDisabled: Color.lerp(textDisabled, other.textDisabled, t)!, textGold: Color.lerp(textGold, other.textGold, t)!, textOnPrimary: Color.lerp(textOnPrimary, other.textOnPrimary, t)!, textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!, textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!);
  }
}

/// Color roles for the kids identity. Same names in light and dark.
@immutable
class KidsColors extends ThemeExtension<KidsColors> {
  const KidsColors({required this.bgCanvas, required this.bgSurface, required this.focusRing, required this.shadowPalm, required this.shadowSand, required this.shadowSky, required this.shadowSunset, required this.surfaceDisabled, required this.surfaceNight, required this.surfacePalm, required this.surfaceRaised, required this.surfaceSand, required this.surfaceSky, required this.surfaceSunset, required this.textOnNight, required this.textOnSand, required this.textOnSurface, required this.textPalm, required this.textPrimary, required this.textSand, required this.textSecondary, required this.textSky, required this.textSunset});
  final Color bgCanvas; // bg/canvas
  final Color bgSurface; // bg/surface
  final Color focusRing; // focus/ring
  final Color shadowPalm; // shadow/palm
  final Color shadowSand; // shadow/sand
  final Color shadowSky; // shadow/sky
  final Color shadowSunset; // shadow/sunset
  final Color surfaceDisabled; // surface/disabled
  final Color surfaceNight; // surface/night
  final Color surfacePalm; // surface/palm
  final Color surfaceRaised; // surface/raised
  final Color surfaceSand; // surface/sand
  final Color surfaceSky; // surface/sky
  final Color surfaceSunset; // surface/sunset
  final Color textOnNight; // text/on-night
  final Color textOnSand; // text/on-sand
  final Color textOnSurface; // text/on-surface
  final Color textPalm; // text/palm
  final Color textPrimary; // text/primary
  final Color textSand; // text/sand
  final Color textSecondary; // text/secondary
  final Color textSky; // text/sky
  final Color textSunset; // text/sunset

  static const light = KidsColors(bgCanvas: Color(0xFFFFF7E8), bgSurface: Color(0xFFFFFFFF), focusRing: Color(0xFF2B2540), shadowPalm: Color(0xFF3F8350), shadowSand: Color(0xFFC9923B), shadowSky: Color(0xFF4E9CB8), shadowSunset: Color(0xFFC9643A), surfaceDisabled: Color(0xFFEFE6D6), surfaceNight: Color(0xFF2E3A6B), surfacePalm: Color(0xFF5BAA6A), surfaceRaised: Color(0xFF3A4780), surfaceSand: Color(0xFFF4C77B), surfaceSky: Color(0xFF7EC8E3), surfaceSunset: Color(0xFFF08A5D), textOnNight: Color(0xFFFFFFFF), textOnSand: Color(0xFF2B2540), textOnSurface: Color(0xFF2B2540), textPalm: Color(0xFF2E6B3A), textPrimary: Color(0xFF2B2540), textSand: Color(0xFF8A5A12), textSecondary: Color(0xFF5C5470), textSky: Color(0xFF1D5E78), textSunset: Color(0xFFA9461F));

  static const dark = KidsColors(bgCanvas: Color(0xFF1F2850), bgSurface: Color(0xFF2E3A6B), focusRing: Color(0xFFFFFFFF), shadowPalm: Color(0xFF3F8350), shadowSand: Color(0xFFB98A3A), shadowSky: Color(0xFF4E9CB8), shadowSunset: Color(0xFFC9643A), surfaceDisabled: Color(0xFFEFE6D6), surfaceNight: Color(0xFF2E3A6B), surfacePalm: Color(0xFF5BAA6A), surfaceRaised: Color(0xFF3A4780), surfaceSand: Color(0xFFF4C77B), surfaceSky: Color(0xFF7EC8E3), surfaceSunset: Color(0xFFF08A5D), textOnNight: Color(0xFFFFFFFF), textOnSand: Color(0xFF2B2540), textOnSurface: Color(0xFF2B2540), textPalm: Color(0xFF2E6B3A), textPrimary: Color(0xFFFFFFFF), textSand: Color(0xFFF4C77B), textSecondary: Color(0xFFD5D9EC), textSky: Color(0xFF1D5E78), textSunset: Color(0xFFA9461F));

  @override
  KidsColors copyWith() => this;

  @override
  KidsColors lerp(ThemeExtension<KidsColors>? other, double t) {
    if (other is! KidsColors) return this;
    return KidsColors(bgCanvas: Color.lerp(bgCanvas, other.bgCanvas, t)!, bgSurface: Color.lerp(bgSurface, other.bgSurface, t)!, focusRing: Color.lerp(focusRing, other.focusRing, t)!, shadowPalm: Color.lerp(shadowPalm, other.shadowPalm, t)!, shadowSand: Color.lerp(shadowSand, other.shadowSand, t)!, shadowSky: Color.lerp(shadowSky, other.shadowSky, t)!, shadowSunset: Color.lerp(shadowSunset, other.shadowSunset, t)!, surfaceDisabled: Color.lerp(surfaceDisabled, other.surfaceDisabled, t)!, surfaceNight: Color.lerp(surfaceNight, other.surfaceNight, t)!, surfacePalm: Color.lerp(surfacePalm, other.surfacePalm, t)!, surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!, surfaceSand: Color.lerp(surfaceSand, other.surfaceSand, t)!, surfaceSky: Color.lerp(surfaceSky, other.surfaceSky, t)!, surfaceSunset: Color.lerp(surfaceSunset, other.surfaceSunset, t)!, textOnNight: Color.lerp(textOnNight, other.textOnNight, t)!, textOnSand: Color.lerp(textOnSand, other.textOnSand, t)!, textOnSurface: Color.lerp(textOnSurface, other.textOnSurface, t)!, textPalm: Color.lerp(textPalm, other.textPalm, t)!, textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!, textSand: Color.lerp(textSand, other.textSand, t)!, textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!, textSky: Color.lerp(textSky, other.textSky, t)!, textSunset: Color.lerp(textSunset, other.textSunset, t)!);
  }
}

/// Spacing scale (logical px).
abstract final class Space {
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s48 = 48;
  static const double s64 = 64;
}

/// Corner radii.
abstract final class Radii {
  static const double adultMd = 8;
  static const double teenMd = 16;
  static const double kidsMd = 20;
  static const double kidsLg = 28;
  static const double pill = 999;
}

/// Touch targets and icon metrics.
abstract final class Sizes {
  static const double touchAdult = 44;
  static const double touchKids = 56;
  static const double touchYoung = 64;
  static const double iconGrid = 24;
  static const double iconStrokeAdult = 1.5;
  static const double iconStrokeKids = 2.25;
}

/// Font families — bundle the files locally; the app works offline.
abstract final class Fonts {
  static const String adultUi = 'IBM Plex Sans Arabic';
  static const String adultDisplay = 'Amiri';
  static const String quran = 'KFGQPC Uthmanic Script HAFS';
  static const String kids = 'Baloo Bhaijaan 2';
  static const String latinAdultUi = 'IBM Plex Sans';
  static const String latinKids = 'Baloo 2';
}

/// Type scale — adult.
abstract final class AdultType {
  static const double caption = 12;
  static const double label = 14;
  static const double body = 16;
  static const double bodyLg = 18;
  static const double heading = 22;
  static const double title = 28;
  static const double display = 36;
}

/// Type scale — kids.
abstract final class KidsType {
  static const double caption = 16;
  static const double label = 18;
  static const double body = 20;
  static const double button = 24;
  static const double heading = 28;
  static const double title = 36;
  static const double display = 48;
}

/// Arabic line heights.
abstract final class LineHeights {
  static const double ui = 1.6;
  static const double reading = 1.8;
  static const double quran = 2.0;
  static const double poetry = 2.0;
}

/// Motion. Route every duration through [Motion.of] so 'reduce motion' is honoured.
abstract final class Motion {
  static const adultShort = Duration(milliseconds: 200);
  static const adultLong = Duration(milliseconds: 300);
  static const adultCurve = Curves.easeOut;
  static const kidsShort = Duration(milliseconds: 300);
  static const kidsLong = Duration(milliseconds: 500);
  static const kidsCurve = Curves.easeOutBack;
  static const celebrateMax = Duration(milliseconds: 2000);
  static const reduced = Duration(milliseconds: 150);

  static Duration of(BuildContext context, Duration d) =>
      MediaQuery.of(context).disableAnimations ? reduced : d;
}
