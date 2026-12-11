import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('tr'),
    Locale('en'),
  ];

  /// Kısa uygulama adı
  ///
  /// In tr, this message translates to:
  /// **'HadiKonuş'**
  String get appName;

  /// Açılış alt yazısı
  ///
  /// In tr, this message translates to:
  /// **'Sesli Sohbet'**
  String get appTagline;

  /// No description provided for @splashLoading.
  ///
  /// In tr, this message translates to:
  /// **'Hazırlanıyor'**
  String get splashLoading;

  /// No description provided for @homeTitle.
  ///
  /// In tr, this message translates to:
  /// **'Ana sayfa'**
  String get homeTitle;

  /// No description provided for @homeWelcome.
  ///
  /// In tr, this message translates to:
  /// **'Hoş geldin'**
  String get homeWelcome;

  /// No description provided for @homeBody.
  ///
  /// In tr, this message translates to:
  /// **'Canlı odalar birazdan açılacak. Şimdilik görünümü ayarlardan değiştirebilirsin.'**
  String get homeBody;

  /// No description provided for @openSettings.
  ///
  /// In tr, this message translates to:
  /// **'Görünüm ayarları'**
  String get openSettings;

  /// No description provided for @settingsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlar'**
  String get settingsTitle;

  /// No description provided for @themeTitle.
  ///
  /// In tr, this message translates to:
  /// **'Görünüm'**
  String get themeTitle;

  /// No description provided for @themeHelp.
  ///
  /// In tr, this message translates to:
  /// **'Seçimin bu telefonda hatırlanır.'**
  String get themeHelp;

  /// No description provided for @themeSystem.
  ///
  /// In tr, this message translates to:
  /// **'Sistem'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In tr, this message translates to:
  /// **'Gündüz'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In tr, this message translates to:
  /// **'Gece'**
  String get themeDark;

  /// No description provided for @serverReady.
  ///
  /// In tr, this message translates to:
  /// **'Sunucu ayarları hazır.'**
  String get serverReady;

  /// No description provided for @serverMissing.
  ///
  /// In tr, this message translates to:
  /// **'Sunucu henüz bağlanmadı. Bağlamak için proje notundaki adımları izle.'**
  String get serverMissing;

  /// No description provided for @serverFailed.
  ///
  /// In tr, this message translates to:
  /// **'Sunucu ayarları var ama bağlantı kurulamadı. Adresi ve anahtarı kontrol et.'**
  String get serverFailed;

  /// No description provided for @voiceWaiting.
  ///
  /// In tr, this message translates to:
  /// **'Sesli oda sıradaki aşamada açılacak.'**
  String get voiceWaiting;

  /// No description provided for @voiceReady.
  ///
  /// In tr, this message translates to:
  /// **'Ses anahtarı hazır. Odalar sıradaki aşamada açılacak.'**
  String get voiceReady;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
