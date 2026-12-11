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
  String get homeBody =>
      'Live rooms are coming next. For now, you can change the look from settings.';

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
}
