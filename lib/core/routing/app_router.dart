import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:hadikonus/core/routing/routes.dart';
import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
import 'package:hadikonus/features/auth/presentation/login_screen.dart';
import 'package:hadikonus/features/auth/presentation/signup_screen.dart';
import 'package:hadikonus/features/home/presentation/home_screen.dart';
import 'package:hadikonus/features/home/presentation/shell_screen.dart';
import 'package:hadikonus/features/mall/presentation/mall_screen.dart';
import 'package:hadikonus/features/mall/presentation/special_id_screen.dart';
import 'package:hadikonus/features/profile/presentation/edit_profile_screen.dart';
import 'package:hadikonus/features/profile/presentation/level_info_screen.dart';
import 'package:hadikonus/features/profile/presentation/profile_screen.dart';
import 'package:hadikonus/features/rooms/presentation/room_screen.dart';
import 'package:hadikonus/features/settings/presentation/settings_screen.dart';
import 'package:hadikonus/features/games/presentation/games_hub_screen.dart';
import 'package:hadikonus/features/games/presentation/leaderboard_screen.dart';
import 'package:hadikonus/features/games/presentation/social_dice_screen.dart';
import 'package:hadikonus/features/social/presentation/dm_thread_screen.dart';
import 'package:hadikonus/features/social/presentation/family_chat_screen.dart';
import 'package:hadikonus/features/social/presentation/family_detail_screen.dart';
import 'package:hadikonus/features/social/presentation/notifications_screen.dart';
import 'package:hadikonus/features/social/presentation/social_hub_screen.dart';
import 'package:hadikonus/features/splash/presentation/splash_screen.dart';
import 'package:hadikonus/features/social/presentation/dm_inbox_screen.dart';
import 'package:hadikonus/features/mall/presentation/bag_screen.dart';
import 'package:hadikonus/features/mall/presentation/svip_screen.dart';
import 'package:hadikonus/features/mall/presentation/vip_privileges_screen.dart';
import 'package:hadikonus/features/wallet/presentation/wallet_screen.dart';

final splashDelayProvider = Provider<Duration>(
  (ref) => const Duration(milliseconds: 900),
);

final appRouterProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authListenableProvider);

  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: auth,
    redirect: (context, state) {
      final loggedIn = auth.isLoggedIn;
      final location = state.matchedLocation;
      final isSplash = location == AppRoutes.splash;
      final isAuthRoute =
          location == AppRoutes.login || location == AppRoutes.signup;

      if (isSplash) {
        return null;
      }
      if (!loggedIn && !isAuthRoute) {
        return AppRoutes.login;
      }
      if (loggedIn && isAuthRoute) {
        return AppRoutes.home;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.signup,
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.levelInfo,
        builder: (context, state) => const LevelInfoScreen(),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: AppRoutes.socialDice,
        builder: (context, state) => const SocialDiceScreen(),
      ),
      GoRoute(
        path: AppRoutes.room,
        builder: (context, state) {
          final roomId = state.pathParameters['roomId']!;
          return RoomScreen(roomId: roomId);
        },
      ),
      GoRoute(
        path: AppRoutes.dm,
        builder: (context, state) {
          final userId = state.pathParameters['userId']!;
          return DmThreadScreen(otherUserId: userId);
        },
      ),
      GoRoute(
        path: AppRoutes.familyDetail,
        builder: (context, state) {
          final familyId = state.pathParameters['familyId']!;
          return FamilyDetailScreen(familyId: familyId);
        },
      ),
      GoRoute(
        path: AppRoutes.familyChat,
        builder: (context, state) {
          final familyId = state.pathParameters['familyId']!;
          return FamilyChatScreen(familyId: familyId);
        },
      ),
      GoRoute(
        path: AppRoutes.leaderboard,
        builder: (context, state) => const LeaderboardScreen(),
      ),
      GoRoute(
        path: '/wallet',
        builder: (context, state) {
          final tab = state.uri.queryParameters['tab'];
          return WalletScreen(initialTab: tab);
        },
      ),
      GoRoute(
        path: AppRoutes.specialId,
        builder: (context, state) => const SpecialIdScreen(),
      ),
      GoRoute(
        path: AppRoutes.bag,
        builder: (context, state) => const BagScreen(),
      ),
      GoRoute(
        path: AppRoutes.vip,
        builder: (context, state) => const VipPrivilegesScreen(),
      ),
      GoRoute(
        path: AppRoutes.svip,
        builder: (context, state) => const SvipScreen(),
      ),
      GoRoute(
        path: AppRoutes.mall,
        builder: (context, state) => const MallScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return ShellScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.games,
                builder: (context, state) => const GamesHubScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.social,
                builder: (context, state) => const SocialHubScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.wallet,
                builder: (context, state) => const DmInboxScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (context, state) => const EditProfileScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
