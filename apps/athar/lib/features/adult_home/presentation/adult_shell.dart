import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

/// Adult navigation: bottom bar under 600 px, side rail from 600 px (ARCHITECTURE §5).
/// Desktop shortcuts: Ctrl/Cmd+K = search.
class AdultShell extends StatelessWidget {
  const AdultShell({super.key, required this.location, required this.child});
  final String location;
  final Widget child;

  static const _tabs = [
    ('/adult', 'الرئيسية', Icons.home_outlined, Icons.home),
    ('/adult/timeline', 'الخط الزمني', Icons.timeline_outlined, Icons.timeline),
    ('/adult/map', 'الخريطة', Icons.map_outlined, Icons.map),
    ('/adult/bookmarks', 'المحفوظات', Icons.bookmark_outline, Icons.bookmark),
    ('/adult/more', 'المزيد', Icons.menu, Icons.menu),
  ];

  int get _index {
    for (var i = _tabs.length - 1; i > 0; i--) {
      if (location.startsWith(_tabs[i].$1)) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 600;
    void go(int i) => context.go(_tabs[i].$1);
    final body = CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): () => context.push('/adult/search'),
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () => context.push('/adult/search'),
      },
      child: Focus(autofocus: true, child: child),
    );
    if (!wide) {
      return Scaffold(
        body: body,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: go,
          destinations: [for (final t in _tabs) NavigationDestination(icon: Icon(t.$3), selectedIcon: Icon(t.$4), label: t.$2)],
        ),
      );
    }
    return Scaffold(
      body: Row(children: [
        NavigationRail(
          selectedIndex: _index,
          onDestinationSelected: go,
          labelType: NavigationRailLabelType.all,
          destinations: [for (final t in _tabs) NavigationRailDestination(icon: Icon(t.$3), selectedIcon: Icon(t.$4), label: Text(t.$2))],
        ),
        const VerticalDivider(width: 1),
        Expanded(child: body),
      ]),
    );
  }
}
