import 'package:athar_design_system/athar_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../shared/preview_banner.dart';
import 'providers.dart';
import 'router.dart';

class AtharApp extends ConsumerWidget {
  const AtharApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scale = ref.watch(textScaleProvider);
    final reduce = ref.watch(reduceMotionProvider);
    return MaterialApp.router(
      title: 'أثَر',
      debugShowCheckedModeBanner: false,
      routerConfig: ref.watch(routerProvider),
      theme: AppTheme.adult(Brightness.light),
      darkTheme: AppTheme.adult(Brightness.dark),
      themeMode: ref.watch(themeModeProvider),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // Kids screens wrap themselves in KidsScope (AppTheme.kids).
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: TextScaler.linear(mq.textScaler.scale(1) * scale),
            disableAnimations: mq.disableAnimations || reduce,
          ),
          child: PreviewBanner(child: child ?? const SizedBox.shrink()),
        );
      },
    );
  }
}
