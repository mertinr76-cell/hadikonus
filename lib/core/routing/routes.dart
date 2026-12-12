abstract final class AppRoutes {
  static const splash = '/';
  static const login = '/login';
  static const signup = '/signup';
  static const home = '/app/home';
  static const social = '/app/social';
  static const mall = '/mall';
  static const games = '/app/games';
  static const wallet = '/app/wallet';
  static const profile = '/app/profile';
  static const settings = '/settings';
  static const editProfile = '/app/profile/edit';
  static const specialId = '/special-id';
  static const bag = '/bag';
  static const vip = '/vip';
  static const svip = '/svip';
  static const levelInfo = '/level-info';
  static const notifications = '/notifications';
  static const socialDice = '/games/dice';
  static const room = '/room/:roomId';
  static const dm = '/dm/:userId';
  static const familyDetail = '/family/:familyId';
  static const familyChat = '/family/:familyId/chat';
  static const leaderboard = '/leaderboard';

  static const appPrefix = '/app';

  static String roomPath(String roomId) => '/room/$roomId';
  static String dmPath(String userId) => '/dm/$userId';
  static String familyDetailPath(String familyId) => '/family/$familyId';
  static String familyChatPath(String familyId) => '/family/$familyId/chat';
}
