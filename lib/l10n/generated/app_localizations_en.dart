// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'HadiKonuş';

  @override
  String get appTagline => 'Voice Chat';

  @override
  String get splashLoading => 'Getting ready';

  @override
  String get homeTitle => 'Home';

  @override
  String get homeWelcome => 'Welcome';

  @override
  String homeHello(String name) {
    return 'Hello $name';
  }

  @override
  String get homeBody =>
      'Live rooms come next. You can claim the daily reward and browse the mall.';

  @override
  String get openSettings => 'Appearance settings';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get themeTitle => 'Appearance';

  @override
  String get themeHelp => 'This choice is remembered on this phone.';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Day';

  @override
  String get themeDark => 'Night';

  @override
  String get serverReady => 'Server settings are ready.';

  @override
  String get serverMissing =>
      'The server is not connected yet. Follow the steps in the project notes.';

  @override
  String get serverFailed =>
      'Server settings exist, but the connection failed. Check the address and key.';

  @override
  String get voiceWaiting => 'Voice rooms open in the next stage.';

  @override
  String get voiceReady =>
      'The voice key is ready. Rooms open in the next stage.';

  @override
  String get loginTitle => 'Sign in to your account';

  @override
  String get signupTitle => 'Create an account';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get passwordHint =>
      'At least 8 characters; uppercase and a special character help';

  @override
  String get displayNameLabel => 'Display name';

  @override
  String get usernameLabel => 'Username';

  @override
  String get bioLabel => 'About';

  @override
  String get emailInvalid => 'Enter a valid email';

  @override
  String get passwordTooShort => 'Password must be at least 8 characters';

  @override
  String get requiredField => 'This field is required';

  @override
  String get loginAction => 'Sign in';

  @override
  String get signupAction => 'Sign up';

  @override
  String get goToSignup => 'No account? Sign up';

  @override
  String get goToLogin => 'Already have an account? Sign in';

  @override
  String get pleaseWait => 'Please wait';

  @override
  String get checkEmail =>
      'We sent a confirmation link. Confirm it, then sign in.';

  @override
  String get navHome => 'Home';

  @override
  String get navMall => 'Mall';

  @override
  String get navWallet => 'Wallet';

  @override
  String get navProfile => 'Profile';

  @override
  String get coinsLabel => 'Coins';

  @override
  String get diamondsLabel => 'Diamonds';

  @override
  String get claimDailyReward => 'Claim daily reward';

  @override
  String dailyRewardSuccess(int coins) {
    return 'You earned $coins coins';
  }

  @override
  String get roomsComingSoon => 'Voice rooms open in stage 3.';

  @override
  String get mallTitle => 'Mall';

  @override
  String get mallProducts => 'Products';

  @override
  String get nobleTitle => 'Noble';

  @override
  String get buyAction => 'Buy';

  @override
  String get ownedLabel => 'Owned';

  @override
  String get freeLabel => 'Free';

  @override
  String get purchaseSuccess => 'Purchased';

  @override
  String get nobleSuccess => 'Noble card is active';

  @override
  String get daysLabel => 'days';

  @override
  String get seeVisitorsPerk => 'See visitors';

  @override
  String get kindBubble => 'Bubble';

  @override
  String get kindFrame => 'Frame';

  @override
  String get kindEntrance => 'Entrance';

  @override
  String get kindTheme => 'Room theme';

  @override
  String get kindLuckyId => 'Lucky ID';

  @override
  String get walletTitle => 'Wallet';

  @override
  String get convertTitle => 'Convert diamonds to coins';

  @override
  String get convertHelp =>
      'Default rate: 10 diamonds ≈ 1 coin. Leftover diamonds stay in the wallet.';

  @override
  String get convertAction => 'Convert';

  @override
  String convertSuccess(int coins) {
    return '$coins coins were added';
  }

  @override
  String get invalidAmount => 'Enter a valid amount';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileMissing => 'Profile not found';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get saveAction => 'Save';

  @override
  String get signOut => 'Sign out';

  @override
  String get levelLabel => 'Level';

  @override
  String get luckyIdLabel => 'Lucky ID';
}
