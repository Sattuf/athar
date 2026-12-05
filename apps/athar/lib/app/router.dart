import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Routes mirror docs/SCREENS.md 1:1. Add a route = add a row there and a screenshot in docs/screens/.
final routerProvider = Provider<GoRouter>((ref) => GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, __) => const _Todo('Splash')),
        GoRoute(path: '/age', builder: (_, __) => const _Todo('Age')),
        GoRoute(path: '/adult', builder: (_, __) => const _Todo('A-Home'), routes: [
          GoRoute(path: 'event/:id', builder: (_, s) => _Todo('A-Event ${s.pathParameters['id']}')),
          GoRoute(path: 'timeline', builder: (_, __) => const _Todo('A-Timeline')),
          GoRoute(path: 'map', builder: (_, __) => const _Todo('A-Map')),
          GoRoute(path: 'person/:id', builder: (_, s) => _Todo('A-Person ${s.pathParameters['id']}')),
          GoRoute(path: 'poem/:id', builder: (_, s) => _Todo('A-Poem ${s.pathParameters['id']}')),
          GoRoute(path: 'search', builder: (_, __) => const _Todo('A-Search')),
        ]),
        GoRoute(path: '/kids', builder: (_, __) => const _Todo('K-Home / K-Young'), routes: [
          GoRoute(path: 'journey', builder: (_, __) => const _Todo('K-Journey')),
          GoRoute(path: 'story/:scene', builder: (_, s) => _Todo('K-Story ${s.pathParameters['scene']}')),
          GoRoute(path: 'game/order', builder: (_, __) => const _Todo('K-Order')),
          GoRoute(path: 'game/walk', builder: (_, __) => const _Todo('K-Walk')),
          GoRoute(path: 'reward', builder: (_, __) => const _Todo('K-Reward')),
        ]),
        GoRoute(path: '/parents', builder: (_, __) => const _Todo('P-Dashboard'), routes: [
          GoRoute(path: 'settings', builder: (_, __) => const _Todo('P-Settings')),
        ]),
      ],
    ));

class _Todo extends StatelessWidget {
  const _Todo(this.name);
  final String name;
  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: Text('TODO: $name — see docs/screens/')));
}
