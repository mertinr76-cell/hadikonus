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

  /// No description provided for @appName.
  ///
  /// In tr, this message translates to:
  /// **'HadiKonuş'**
  String get appName;

  /// No description provided for @appTagline.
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

  /// No description provided for @homeHello.
  ///
  /// In tr, this message translates to:
  /// **'Merhaba {name}'**
  String homeHello(String name);

  /// No description provided for @homeBody.
  ///
  /// In tr, this message translates to:
  /// **'Canlı odalar sıradaki aşamada. Günlük ödülünü alabilir, mağazaya bakabilirsin.'**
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

  /// No description provided for @loginTitle.
  ///
  /// In tr, this message translates to:
  /// **'Hesabına giriş yap'**
  String get loginTitle;

  /// No description provided for @signupTitle.
  ///
  /// In tr, this message translates to:
  /// **'Hesap oluştur'**
  String get signupTitle;

  /// No description provided for @emailLabel.
  ///
  /// In tr, this message translates to:
  /// **'E-posta'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In tr, this message translates to:
  /// **'Şifre'**
  String get passwordLabel;

  /// No description provided for @passwordHint.
  ///
  /// In tr, this message translates to:
  /// **'En az 8 karakter, büyük harf ve özel karakter önerilir'**
  String get passwordHint;

  /// No description provided for @displayNameLabel.
  ///
  /// In tr, this message translates to:
  /// **'Görünen ad'**
  String get displayNameLabel;

  /// No description provided for @usernameLabel.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı adı'**
  String get usernameLabel;

  /// No description provided for @bioLabel.
  ///
  /// In tr, this message translates to:
  /// **'Hakkında'**
  String get bioLabel;

  /// No description provided for @emailInvalid.
  ///
  /// In tr, this message translates to:
  /// **'Geçerli bir e-posta yaz'**
  String get emailInvalid;

  /// No description provided for @passwordTooShort.
  ///
  /// In tr, this message translates to:
  /// **'Şifre en az 8 karakter olmalı'**
  String get passwordTooShort;

  /// No description provided for @requiredField.
  ///
  /// In tr, this message translates to:
  /// **'Bu alan zorunlu'**
  String get requiredField;

  /// No description provided for @loginAction.
  ///
  /// In tr, this message translates to:
  /// **'Giriş yap'**
  String get loginAction;

  /// No description provided for @signupAction.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt ol'**
  String get signupAction;

  /// No description provided for @goToSignup.
  ///
  /// In tr, this message translates to:
  /// **'Hesabın yok mu? Kayıt ol'**
  String get goToSignup;

  /// No description provided for @goToLogin.
  ///
  /// In tr, this message translates to:
  /// **'Zaten hesabın var mı? Giriş yap'**
  String get goToLogin;

  /// No description provided for @pleaseWait.
  ///
  /// In tr, this message translates to:
  /// **'Lütfen bekle'**
  String get pleaseWait;

  /// No description provided for @checkEmail.
  ///
  /// In tr, this message translates to:
  /// **'Mailine onay linki gönderildi. Onaylayıp giriş yap.'**
  String get checkEmail;

  /// No description provided for @navHome.
  ///
  /// In tr, this message translates to:
  /// **'Ana'**
  String get navHome;

  /// No description provided for @navMall.
  ///
  /// In tr, this message translates to:
  /// **'Mağaza'**
  String get navMall;

  /// No description provided for @navWallet.
  ///
  /// In tr, this message translates to:
  /// **'Cüzdan'**
  String get navWallet;

  /// No description provided for @navProfile.
  ///
  /// In tr, this message translates to:
  /// **'Profil'**
  String get navProfile;

  /// No description provided for @coinsLabel.
  ///
  /// In tr, this message translates to:
  /// **'Jeton'**
  String get coinsLabel;

  /// No description provided for @diamondsLabel.
  ///
  /// In tr, this message translates to:
  /// **'Elmas'**
  String get diamondsLabel;

  /// No description provided for @claimDailyReward.
  ///
  /// In tr, this message translates to:
  /// **'Günlük ödülü al'**
  String get claimDailyReward;

  /// No description provided for @dailyRewardSuccess.
  ///
  /// In tr, this message translates to:
  /// **'{coins} jeton kazandın'**
  String dailyRewardSuccess(int coins);

  /// No description provided for @roomsComingSoon.
  ///
  /// In tr, this message translates to:
  /// **'Sesli odalar 3. aşamada açılacak.'**
  String get roomsComingSoon;

  /// No description provided for @mallTitle.
  ///
  /// In tr, this message translates to:
  /// **'Mağaza'**
  String get mallTitle;

  /// No description provided for @mallProducts.
  ///
  /// In tr, this message translates to:
  /// **'Ürünler'**
  String get mallProducts;

  /// No description provided for @nobleTitle.
  ///
  /// In tr, this message translates to:
  /// **'Soylu'**
  String get nobleTitle;

  /// No description provided for @buyAction.
  ///
  /// In tr, this message translates to:
  /// **'Al'**
  String get buyAction;

  /// No description provided for @ownedLabel.
  ///
  /// In tr, this message translates to:
  /// **'Sende var'**
  String get ownedLabel;

  /// No description provided for @freeLabel.
  ///
  /// In tr, this message translates to:
  /// **'Ücretsiz'**
  String get freeLabel;

  /// No description provided for @purchaseSuccess.
  ///
  /// In tr, this message translates to:
  /// **'Satın alındı'**
  String get purchaseSuccess;

  /// No description provided for @nobleSuccess.
  ///
  /// In tr, this message translates to:
  /// **'Soylu kartın aktif'**
  String get nobleSuccess;

  /// No description provided for @daysLabel.
  ///
  /// In tr, this message translates to:
  /// **'gün'**
  String get daysLabel;

  /// No description provided for @seeVisitorsPerk.
  ///
  /// In tr, this message translates to:
  /// **'Ziyaretçileri gör'**
  String get seeVisitorsPerk;

  /// No description provided for @kindBubble.
  ///
  /// In tr, this message translates to:
  /// **'Baloncuk'**
  String get kindBubble;

  /// No description provided for @kindFrame.
  ///
  /// In tr, this message translates to:
  /// **'Çerçeve'**
  String get kindFrame;

  /// No description provided for @kindEntrance.
  ///
  /// In tr, this message translates to:
  /// **'Giriş efekti'**
  String get kindEntrance;

  /// No description provided for @kindTheme.
  ///
  /// In tr, this message translates to:
  /// **'Oda teması'**
  String get kindTheme;

  /// No description provided for @kindLuckyId.
  ///
  /// In tr, this message translates to:
  /// **'Özel numara'**
  String get kindLuckyId;

  /// No description provided for @walletTitle.
  ///
  /// In tr, this message translates to:
  /// **'Cüzdan'**
  String get walletTitle;

  /// No description provided for @convertTitle.
  ///
  /// In tr, this message translates to:
  /// **'Elması jetona çevir'**
  String get convertTitle;

  /// No description provided for @convertHelp.
  ///
  /// In tr, this message translates to:
  /// **'Varsayılan kur: 10 elmas ≈ 1 jeton. Artan elmas cüzdanda kalır.'**
  String get convertHelp;

  /// No description provided for @convertAction.
  ///
  /// In tr, this message translates to:
  /// **'Çevir'**
  String get convertAction;

  /// No description provided for @convertSuccess.
  ///
  /// In tr, this message translates to:
  /// **'{coins} jeton hesabına geçti'**
  String convertSuccess(int coins);

  /// No description provided for @invalidAmount.
  ///
  /// In tr, this message translates to:
  /// **'Geçerli bir miktar yaz'**
  String get invalidAmount;

  /// No description provided for @profileTitle.
  ///
  /// In tr, this message translates to:
  /// **'Profil'**
  String get profileTitle;

  /// No description provided for @profileMissing.
  ///
  /// In tr, this message translates to:
  /// **'Profil bulunamadı'**
  String get profileMissing;

  /// No description provided for @editProfile.
  ///
  /// In tr, this message translates to:
  /// **'Profili düzenle'**
  String get editProfile;

  /// No description provided for @saveAction.
  ///
  /// In tr, this message translates to:
  /// **'Kaydet'**
  String get saveAction;

  /// No description provided for @signOut.
  ///
  /// In tr, this message translates to:
  /// **'Çıkış yap'**
  String get signOut;

  /// No description provided for @levelLabel.
  ///
  /// In tr, this message translates to:
  /// **'Seviye'**
  String get levelLabel;

  /// No description provided for @luckyIdLabel.
  ///
  /// In tr, this message translates to:
  /// **'Özel numara'**
  String get luckyIdLabel;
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
