abstract final class AppRoutes {
  static const splash = '/';
  static const login = '/login';
  static const signup = '/signup';
  static const home = '/app/home';
  static const mall = '/app/mall';
  static const wallet = '/app/wallet';
  static const profile = '/app/profile';
  static const settings = '/settings';
  static const editProfile = '/app/profile/edit';
  static const room = '/room/:roomId';

  static const appPrefix = '/app';

  static String roomPath(String roomId) => '/room/$roomId';
}
