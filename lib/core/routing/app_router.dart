import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:hadikonus/core/routing/routes.dart';
import 'package:hadikonus/features/home/presentation/home_screen.dart';
import 'package:hadikonus/features/settings/presentation/settings_screen.dart';
import 'package:hadikonus/features/splash/presentation/splash_screen.dart';

final splashDelayProvider = Provider<Duration>(
  (ref) => const Duration(milliseconds: 900),
);

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
