import 'package:athar/app/app.dart';
import 'package:athar/app/providers.dart';
import 'package:athar/app/router.dart';
import 'package:athar_user_data/athar_user_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

/// Every route renders at 360×800 (the smallest supported width), RTL, light and dark, without
/// overflow or exceptions (AGENTS.md §1.7).
void main() {
  const adultRoutes = [
    '/', '/age', '/adult', '/adult/map', '/adult/bookmarks', '/adult/more', '/adult/event/hijra',
    '/adult/people', '/adult/person/abu_bakr', '/adult/person/asma', '/adult/poems', '/adult/poem/umm_mabad', '/adult/search',
    '/parents',
  ];
  const kidsRoutes = ['/kids', '/kids/journey', '/kids/story/0', '/kids/game/order', '/kids/game/walk', '/kids/reward?stars=3'];

  Future<void> pumpAt(WidgetTester tester, TestServices s, String location, ThemeMode mode) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        servicesProvider.overrideWithValue(s.services),
        routerProvider.overrideWithValue(buildRouter(initialLocation: location)),
        themeModeProvider.overrideWithValue(mode),
      ],
      child: const AtharApp(),
    ));
    // Real async work (Drift isolate-free memory DB) needs real time; then settle frames.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> unmount(WidgetTester tester, TestServices s) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(s.close);
  }

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    for (final route in adultRoutes) {
      testWidgets('$route renders (${mode.name})', (tester) async {
        final s = TestServices.create();
        await tester.runAsync(s.activeAdult);
        await pumpAt(tester, s, route, mode);
        expect(tester.takeException(), isNull);
        expect(find.byType(Directionality), findsWidgets);
        expect(Directionality.of(tester.element(find.byType(Scaffold).first)), TextDirection.rtl);
        await unmount(tester, s);
      });
    }
    for (final level in [ProfileLevel.young, ProfileLevel.kids, ProfileLevel.teen]) {
      for (final route in kidsRoutes) {
        testWidgets('$route renders for ${level.name} (${mode.name})', (tester) async {
          final s = TestServices.create();
          await tester.runAsync(() => s.activeChild(level));
          await pumpAt(tester, s, route, mode);
          expect(tester.takeException(), isNull);
          await unmount(tester, s);
        });
      }
    }
  }

  testWidgets('draft content shows the preview banner', (tester) async {
    final s = TestServices.create();
    await tester.runAsync(s.activeAdult);
    await pumpAt(tester, s, '/adult', ThemeMode.light);
    expect(find.textContaining('نسخة معاينة'), findsOneWidget);
    await unmount(tester, s);
  });

  testWidgets('approved content shows no banner', (tester) async {
    final s = TestServices.create(drafts: false);
    await tester.runAsync(s.activeAdult);
    await pumpAt(tester, s, '/adult', ThemeMode.light);
    expect(find.textContaining('نسخة معاينة'), findsNothing);
    await unmount(tester, s);
  });

  testWidgets('no content: calm notice, no crash', (tester) async {
    final s = TestServices.create(emptyContent: true);
    await tester.runAsync(s.activeAdult);
    await pumpAt(tester, s, '/adult/event/hijra', ThemeMode.light);
    expect(tester.takeException(), isNull);
    await unmount(tester, s);
  });

  testWidgets('parents area is gated', (tester) async {
    final s = TestServices.create();
    await tester.runAsync(s.activeAdult);
    await pumpAt(tester, s, '/parents', ThemeMode.light);
    expect(find.text('هذا القسم للوالدين'), findsOneWidget);
    expect(find.text('لوحة الوالدين'), findsNothing);
    await unmount(tester, s);
  });
}
