import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_state.dart';
import '../../features/home/home_screen.dart';
import '../../features/ar_view/ar_camera_screen.dart';
import '../../features/exhibits/exhibit_detail_screen.dart';
import '../../features/navigation/museum_map_screen.dart';
import '../../features/gamification/quiz_screen.dart';
import '../../features/gamification/treasure_hunt_screen.dart';
import '../../features/collection/my_collection_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/tours/tour_player_screen.dart';
import '../../shared/widgets/scaffold_with_nav_bar.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authAsync = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: '/home',
    debugLogDiagnostics: false,
    redirect: (context, state) {
      // Allow navigation while auth state is loading
      if (authAsync.isLoading) return null;
      final isAuth      = authAsync.value != null;
      final isLoginPage = state.matchedLocation == '/login';
      if (!isAuth && !isLoginPage) return '/login';
      if (isAuth  &&  isLoginPage) return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path:    '/login',
        builder: (_, __) => const LoginScreen(),
      ),

      // Bottom nav shell
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => ScaffoldWithNavBar(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/home',       builder: (_, __) => const HomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/map',        builder: (_, __) => const MuseumMapScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/collection', builder: (_, __) => const MyCollectionScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/settings',   builder: (_, __) => const SettingsScreen()),
          ]),
        ],
      ),

      // Top-level routes (pushed over nav shell)
      GoRoute(
        path:    '/ar',
        builder: (_, state) => ARCameraScreen(
          initialExhibitId: state.uri.queryParameters['exhibitId'],
        ),
      ),
      GoRoute(
        path:    '/exhibits/:id',
        builder: (_, state) => ExhibitDetailScreen(
          exhibitId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path:    '/quiz/:exhibitId',
        builder: (_, state) => QuizScreen(
          exhibitId: state.pathParameters['exhibitId']!,
        ),
      ),
      GoRoute(
        path:    '/tour/:id',
        builder: (_, state) => TourPlayerScreen(
          tourId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path:    '/treasure-hunt',
        builder: (_, __) => const TreasureHuntScreen(),
      ),
    ],
  );
});
