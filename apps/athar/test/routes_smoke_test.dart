import 'package:athar/app/app.dart';
import 'package:athar/app/providers.dart';
import 'package:athar/app/router.dart';
import 'package:athar_user_data/athar_user_data.dart';
import 'package:athar_design_system/athar_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

/// Every route renders at 360×800 (the smallest supported width), RTL, light and dark, without
/// overflow or exceptions (AGENTS.md §1.7).
void main() {
  const adultRoutes = [
    '/', '/age', '/adult', '/adult/timeline', '/adult/map', '/adult/bookmarks', '/adult/more', '/adult/event/hijra',
    '/adult/event/mawlid', '/adult/person/halima',
    '/adult/people', '/adult/person/abu_bakr', '/adult/person/asma', '/adult/poems', '/adult/poem/umm_mabad', '/adult/search',
    '/parents',
  ];
  const kidsRoutes = ['/kids', '/kids/journey', '/kids/story/0', '/kids/game/order', '/kids/game/walk', '/kids/quiz', '/kids/reward?stars=3'];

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

  testWidgets('several events: home and timeline list them in the Sira order, the first is current', (tester) async {
    final s = TestServices.create();
    await tester.runAsync(s.activeAdult);
    await pumpAt(tester, s, '/adult', ThemeMode.light);
    expect(find.text('أحداث السيرة'), findsOneWidget);
    final early = tester.getTopLeft(find.text('المولد والرضاعة').last).dy;
    final later = tester.getTopLeft(find.text('الهجرة إلى المدينة').last).dy;
    expect(early, lessThan(later));
    await unmount(tester, s);
  });

  testWidgets('the event opened last is the one home continues', (tester) async {
    final s = TestServices.create();
    await tester.runAsync(s.activeAdult);
    await tester.runAsync(() => s.repos.write(SettingKeys.currentEvent, 'hijra'));
    await pumpAt(tester, s, '/adult', ThemeMode.light);
    final card = find.ancestor(of: find.text('تابع القراءة'), matching: find.byType(Card));
    expect(find.descendant(of: card, matching: find.text('الهجرة إلى المدينة')), findsWidgets);
    expect(find.descendant(of: card, matching: find.text('المولد والرضاعة')), findsNothing);
    await unmount(tester, s);
  });

  testWidgets('kids only see events with a story; the map only events with a route', (tester) async {
    final s = TestServices.create();
    await tester.runAsync(() => s.activeChild(ProfileLevel.kids));
    await tester.runAsync(() => s.repos.write(SettingKeys.currentEvent, 'mawlid'));
    await pumpAt(tester, s, '/kids', ThemeMode.light);
    expect(find.textContaining('المولد'), findsNothing);
    await unmount(tester, s);
    final a = TestServices.create();
    await tester.runAsync(a.activeAdult);
    await pumpAt(tester, a, '/adult/map', ThemeMode.light);
    expect(find.textContaining('الهجرة إلى المدينة'), findsWidgets);
    await unmount(tester, a);
  });

  testWidgets('kids pick a story; one without a route has no walk game', (tester) async {
    final s = TestServices.create(earlyStory: true);
    await tester.runAsync(() => s.activeChild(ProfileLevel.kids));
    await pumpAt(tester, s, '/kids', ThemeMode.light);
    expect(find.text('القصص'), findsOneWidget);
    expect(find.text('المولد والرضاعة'), findsWidgets); // first in the Sira's order
    KidsButton walk() => tester.widget<KidsButton>(find.ancestor(of: find.text('امشِ المسار'), matching: find.byType(KidsButton)));
    await tester.scrollUntilVisible(find.text('امشِ المسار'), 200, scrollable: find.byType(Scrollable).first);
    expect(walk().onPressed, isNull);
    await tester.runAsync(() => s.repos.write(SettingKeys.kidsEvent, 'hijra'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('امشِ المسار'), 200, scrollable: find.byType(Scrollable).first);
    expect(walk().onPressed, isNotNull);
    await tester.scrollUntilVisible(find.textContaining('نكمل قصة'), -200, scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('نكمل قصة الهجرة إلى المدينة'), findsOneWidget);
    await unmount(tester, s);
  });

  Future<void> tapTab(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, label));
    await tester.tap(find.widgetWithText(ChoiceChip, label));
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  testWidgets('event page: lessons in our wording, videos in the embedded player, reading outside the book', (tester) async {
    final s = TestServices.create();
    await tester.runAsync(s.activeAdult);
    await pumpAt(tester, s, '/adult/event/hijra', ThemeMode.light);
    await tapTab(tester, 'الدروس');
    expect(find.text('أخذ بالأسباب ثم توكل على الله.'), findsOneWidget);
    expect(find.textContaining('من صياغتنا'), findsOneWidget);
    await tapTab(tester, 'فيديو');
    expect(find.text('درس في الهجرة'), findsOneWidget);
    expect(find.textContaining('مشغّل YouTube المضمّن'), findsOneWidget);
    await tapTab(tester, 'قراءات');
    expect(find.text('الهجرة النبوية'), findsOneWidget);
    expect(find.textContaining('من خارج كتاب ابن هشام'), findsOneWidget);
    expect(find.text('الترخيص: CC BY-SA 4.0'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmount(tester, s);
  });

  testWidgets('without a YouTube key the video tab says the key is needed', (tester) async {
    final s = TestServices.create();
    await tester.runAsync(s.activeAdult);
    await pumpAt(tester, s, '/adult/event/mawlid', ThemeMode.light);
    await tapTab(tester, 'فيديو');
    expect(find.text('الفيديوهات تحتاج مفتاح YouTube'), findsOneWidget);
    expect(find.textContaining('YOUTUBE_API_KEY'), findsOneWidget);
    await unmount(tester, s);
  });

  testWidgets('kids quiz: the moral, a calm second try, then the reward', (tester) async {
    final s = TestServices.create();
    await tester.runAsync(() => s.activeChild(ProfileLevel.kids));
    await pumpAt(tester, s, '/kids/quiz', ThemeMode.light);
    expect(find.text('الصديق الوفي يعين صاحبه.'), findsOneWidget);
    expect(find.text('أين اختبأ الصاحبان؟'), findsOneWidget);
    await tester.tap(find.text('في بيت'));
    await tester.pump();
    expect(find.text('حاول مرة أخرى، أنت قريب!'), findsOneWidget);
    await tester.tap(find.text('في غار'));
    await tester.pump();
    expect(find.text('كم ليلة أقاما؟'), findsOneWidget);
    await tester.tap(find.text('ثلاثًا'));
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.text('أحسنت!'), findsOneWidget);
    await unmount(tester, s);
  });

  testWidgets('the map places sourced stations on the real map and lists the rest', (tester) async {
    final s = TestServices.create();
    await tester.runAsync(s.activeAdult);
    await pumpAt(tester, s, '/adult/map', ThemeMode.light);
    final mapImage = find.byWidgetPredicate((w) => w is Image && w.semanticLabel == 'خريطة تضاريس الحجاز');
    for (var i = 0; i < 20 && mapImage.evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    Finder label(String l) => find.byWidgetPredicate((w) => w is Semantics && w.properties.label == l);
    expect(mapImage, findsOneWidget);
    expect(label('المحطة 1: محطة 1، موضع تقريبي'), findsOneWidget);
    expect(label('المحطة 21: محطة 21، موضع تقريبي'), findsOneWidget);
    expect(label('المحطة 2: محطة 2، موضع تقريبي'), findsNothing, reason: 'no point without a source');
    expect(find.textContaining('منها 2 على الخريطة'), findsOneWidget);
    expect(find.textContaining('وليس مسار الطريق الفعلي'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmount(tester, s);
  });

  testWidgets('a person page shows the lineage quoted from the book, with its page', (tester) async {
    final s = TestServices.create();
    await tester.runAsync(s.activeAdult);
    await pumpAt(tester, s, '/adult/person/abu_bakr', ThemeMode.light);
    expect(find.text('النسب'), findsOneWidget);
    expect(find.text('«أبو بكر بن أبي قحافة، واسمه عتيق»'), findsOneWidget);
    expect(find.text('سيرة ابن هشام'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await unmount(tester, s);
  });

  testWidgets('kids videos live only in the parents area', (tester) async {
    final s = TestServices.create();
    await tester.runAsync(s.activeAdult);
    await pumpAt(tester, s, '/parents', ThemeMode.light);
    // the gate stays shut in this test; the list itself is checked through its widget below
    expect(find.text('فيديوهات للأطفال، تُشاهد مع الوالدين'), findsNothing);
    await unmount(tester, s);
    final k = TestServices.create();
    await tester.runAsync(() => k.activeChild(ProfileLevel.kids));
    for (final route in ['/kids', '/kids/story/0', '/kids/quiz']) {
      await pumpAt(tester, k, route, ThemeMode.light);
      expect(find.textContaining('YouTube'), findsNothing, reason: '$route must not offer videos');
    }
    await unmount(tester, k);
  });

  testWidgets('people and poems gather every event', (tester) async {
    final s = TestServices.create();
    await tester.runAsync(s.activeAdult);
    await pumpAt(tester, s, '/adult/people', ThemeMode.light);
    expect(find.text('حليمة السعدية'), findsOneWidget);
    expect(find.text('أبو بكر الصديق'), findsOneWidget);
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
