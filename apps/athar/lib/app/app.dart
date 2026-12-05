import 'package:athar_design_system/athar_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'router.dart';

class AtharApp extends ConsumerWidget {
  const AtharApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
        title: 'أثَر',
        routerConfig: ref.watch(routerProvider),
        theme: AppTheme.adult(Brightness.light),
        darkTheme: AppTheme.adult(Brightness.dark),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        // Kids screens wrap themselves in Theme(data: AppTheme.kids(...)) — see features/kids_*/presentation.
      );
}
