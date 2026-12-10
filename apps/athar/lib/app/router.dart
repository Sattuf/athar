import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/adult_home/presentation/adult_home_screen.dart';
import '../features/adult_home/presentation/adult_shell.dart';
import '../features/bookmarks/presentation/bookmarks_screen.dart';
import '../features/event/presentation/event_screen.dart';
import '../features/kids/presentation/journey_screen.dart';
import '../features/kids/presentation/kids_home_screen.dart';
import '../features/kids/presentation/kids_scope.dart';
import '../features/kids/presentation/order_game_screen.dart';
import '../features/kids/presentation/quiz_screen.dart';
import '../features/kids/presentation/reward_screen.dart';
import '../features/kids/presentation/story_screen.dart';
import '../features/kids/presentation/walk_game_screen.dart';
import '../features/map/presentation/map_screen.dart';
import '../features/more/presentation/more_screen.dart';
import '../features/onboarding/presentation/age_screen.dart';
import '../features/onboarding/presentation/splash_screen.dart';
import '../features/parents/presentation/dashboard_screen.dart';
import '../features/parents/presentation/parent_gate.dart';
import '../features/parents/presentation/settings_screen.dart';
import '../features/people/presentation/people_screens.dart';
import '../features/poems/presentation/poem_screens.dart';
import '../features/search/presentation/search_screen.dart';
import '../features/timeline/presentation/timeline_screen.dart';

/// Routes mirror docs/SCREENS.md 1:1. Add a route = add a row there and a screenshot in docs/screens/.
GoRouter buildRouter({String initialLocation = '/'}) => GoRouter(
      initialLocation: initialLocation,
      routes: [
        GoRoute(path: '/', builder: (_, __) => const SplashScreen()),
        GoRoute(path: '/age', builder: (_, __) => const AgeScreen()),
        ShellRoute(
          builder: (_, state, child) => AdultShell(location: state.uri.path, child: child),
          routes: [
            GoRoute(path: '/adult', builder: (_, __) => const AdultHomeScreen(), routes: [
              GoRoute(path: 'timeline', builder: (_, __) => const TimelineScreen()),
              GoRoute(path: 'map', builder: (_, __) => const MapScreen()),
              GoRoute(path: 'bookmarks', builder: (_, __) => const BookmarksScreen()),
              GoRoute(path: 'more', builder: (_, __) => const MoreScreen()),
            ]),
          ],
        ),
        GoRoute(path: '/adult/event/:id', builder: (_, s) => EventScreen(eventId: s.pathParameters['id']!)),
        GoRoute(path: '/adult/people', builder: (_, __) => const PeopleScreen()),
        GoRoute(path: '/adult/person/:id', builder: (_, s) => PersonScreen(personId: s.pathParameters['id']!)),
        GoRoute(path: '/adult/poems', builder: (_, __) => const PoemsScreen()),
        GoRoute(path: '/adult/poem/:id', builder: (_, s) => PoemScreen(poemId: s.pathParameters['id']!)),
        GoRoute(path: '/adult/search', builder: (_, __) => const SearchScreen()),
        ShellRoute(
          builder: (_, __, child) => KidsScope(child: child),
          routes: [
            GoRoute(path: '/kids', builder: (_, __) => const KidsHomeScreen(), routes: [
              GoRoute(path: 'journey', builder: (_, __) => const JourneyScreen()),
              GoRoute(path: 'story/:scene', builder: (_, s) => StoryScreen(sceneIndex: int.tryParse(s.pathParameters['scene']!) ?? 0)),
              GoRoute(path: 'game/order', builder: (_, __) => const OrderGameScreen()),
              GoRoute(path: 'game/walk', builder: (_, __) => const WalkGameScreen()),
              GoRoute(path: 'quiz', builder: (_, __) => const QuizScreen()),
              GoRoute(path: 'reward', builder: (_, s) => RewardScreen(stars: int.tryParse(s.uri.queryParameters['stars'] ?? '') ?? 3)),
            ]),
          ],
        ),
        GoRoute(path: '/parents', builder: (_, __) => const ParentGated(child: DashboardScreen()), routes: [
          GoRoute(path: 'settings', builder: (_, __) => const ParentGated(child: SettingsScreen())),
        ]),
      ],
    );

final routerProvider = Provider<GoRouter>((ref) => buildRouter());

/// Shared page padding that also caps reading width on desktop (≤ 760 for reading, ARCHITECTURE §5).
class ReadingWidth extends StatelessWidget {
  const ReadingWidth({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760), child: child));
}
