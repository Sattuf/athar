import 'package:athar/app/providers.dart';
import 'package:athar/shared/place_image.dart';
import 'package:athar_design_system/athar_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// A picture shows as soon as its file is bundled at its fixed path — no code change; until then, a plain placeholder.
void main() {
  Future<void> pump(WidgetTester tester, Set<String> assets, Widget child) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [bundledAssetsProvider.overrideWith((_) async => assets)],
      child: MaterialApp(
        theme: ThemeData(extensions: const [KidsColors.light, AdultColors.light]),
        home: Directionality(textDirection: TextDirection.rtl, child: SizedBox(width: 360, height: 200, child: child)),
      ),
    ));
    await tester.pump();
  }

  const path = 'assets/images/scenes/badr-1.jpg';

  testWidgets('no file yet: placeholder with the scene name, no image', (tester) async {
    await pump(tester, const {}, const PlaceImage(asset: path, label: 'الخروج'));
    expect(find.byType(Image), findsNothing);
    expect(find.text('الخروج'), findsOneWidget);
    expect(find.byIcon(Icons.landscape_outlined), findsOneWidget);
  });

  testWidgets('file bundled at its path: the image is shown', (tester) async {
    await pump(tester, const {path}, const PlaceImage(asset: path, label: 'الخروج'));
    expect(find.byType(Image), findsOneWidget);
    expect((tester.widget<Image>(find.byType(Image)).image as AssetImage).assetName, path);
  });

  testWidgets('event banner: calligraphy until the hero image exists', (tester) async {
    await pump(tester, const {}, const EventBanner(eventId: 'badr', title: 'غزوة بدر'));
    expect(find.text('غزوة بدر'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('event banner: the hero image once its file exists', (tester) async {
    await pump(tester, {eventImagePath('badr')}, const EventBanner(eventId: 'badr', title: 'غزوة بدر'));
    expect(find.byType(Image), findsOneWidget);
  });
}
