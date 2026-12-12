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
  /// **'Canlı odalara gir, mikrofon koltuğuna otur, hediye gönder.'**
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
  /// **'Oda'**
  String get navHome;

  /// No description provided for @navGames.
  ///
  /// In tr, this message translates to:
  /// **'Oyun'**
  String get navGames;

  /// No description provided for @navSocial.
  ///
  /// In tr, this message translates to:
  /// **'Anlar'**
  String get navSocial;

  /// No description provided for @navMall.
  ///
  /// In tr, this message translates to:
  /// **'Mağaza'**
  String get navMall;

  /// No description provided for @navWallet.
  ///
  /// In tr, this message translates to:
  /// **'Mesaj'**
  String get navWallet;

  /// No description provided for @navProfile.
  ///
  /// In tr, this message translates to:
  /// **'Ben'**
  String get navProfile;

  /// No description provided for @socialTitle.
  ///
  /// In tr, this message translates to:
  /// **'Sosyal'**
  String get socialTitle;

  /// No description provided for @momentsTab.
  ///
  /// In tr, this message translates to:
  /// **'Duvar'**
  String get momentsTab;

  /// No description provided for @messagesTab.
  ///
  /// In tr, this message translates to:
  /// **'Mesaj'**
  String get messagesTab;

  /// No description provided for @familyTab.
  ///
  /// In tr, this message translates to:
  /// **'Aile'**
  String get familyTab;

  /// No description provided for @noMomentsYet.
  ///
  /// In tr, this message translates to:
  /// **'Henüz paylaşım yok.'**
  String get noMomentsYet;

  /// No description provided for @newMomentTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yeni paylaşım'**
  String get newMomentTitle;

  /// No description provided for @momentBodyHint.
  ///
  /// In tr, this message translates to:
  /// **'Ne düşünüyorsun?'**
  String get momentBodyHint;

  /// No description provided for @addPhoto.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf ekle'**
  String get addPhoto;

  /// No description provided for @photoSelected.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf seçildi'**
  String get photoSelected;

  /// No description provided for @publishAction.
  ///
  /// In tr, this message translates to:
  /// **'Paylaş'**
  String get publishAction;

  /// No description provided for @commentsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yorumlar'**
  String get commentsTitle;

  /// No description provided for @commentHint.
  ///
  /// In tr, this message translates to:
  /// **'Yorum yaz'**
  String get commentHint;

  /// No description provided for @giftAction.
  ///
  /// In tr, this message translates to:
  /// **'Hediye'**
  String get giftAction;

  /// No description provided for @giftSent.
  ///
  /// In tr, this message translates to:
  /// **'Hediye gönderildi'**
  String get giftSent;

  /// No description provided for @noMessagesYet.
  ///
  /// In tr, this message translates to:
  /// **'Henüz özel mesaj yok.'**
  String get noMessagesYet;

  /// No description provided for @newMessageTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yeni mesaj'**
  String get newMessageTitle;

  /// No description provided for @searchPeopleHint.
  ///
  /// In tr, this message translates to:
  /// **'İsim veya kullanıcı adı ara'**
  String get searchPeopleHint;

  /// No description provided for @directMessageTitle.
  ///
  /// In tr, this message translates to:
  /// **'Özel mesaj'**
  String get directMessageTitle;

  /// No description provided for @startConversationHint.
  ///
  /// In tr, this message translates to:
  /// **'İlk mesajı sen yaz.'**
  String get startConversationHint;

  /// No description provided for @messageHint.
  ///
  /// In tr, this message translates to:
  /// **'Mesaj yaz…'**
  String get messageHint;

  /// No description provided for @voiceNoteLabel.
  ///
  /// In tr, this message translates to:
  /// **'Sesli not'**
  String get voiceNoteLabel;

  /// No description provided for @imageUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Görsel açılamadı'**
  String get imageUnavailable;

  /// No description provided for @createFamilyTitle.
  ///
  /// In tr, this message translates to:
  /// **'Aile kur'**
  String get createFamilyTitle;

  /// No description provided for @createFamilyAction.
  ///
  /// In tr, this message translates to:
  /// **'Aile kur'**
  String get createFamilyAction;

  /// No description provided for @familyNameLabel.
  ///
  /// In tr, this message translates to:
  /// **'Aile adı'**
  String get familyNameLabel;

  /// No description provided for @createAction.
  ///
  /// In tr, this message translates to:
  /// **'Kur'**
  String get createAction;

  /// No description provided for @myFamilyTitle.
  ///
  /// In tr, this message translates to:
  /// **'Ailem'**
  String get myFamilyTitle;

  /// No description provided for @noFamilyYet.
  ///
  /// In tr, this message translates to:
  /// **'Henüz bir ailene katılmadın.'**
  String get noFamilyYet;

  /// No description provided for @familiesTitle.
  ///
  /// In tr, this message translates to:
  /// **'Aileler'**
  String get familiesTitle;

  /// No description provided for @noFamiliesYet.
  ///
  /// In tr, this message translates to:
  /// **'Henüz aile yok.'**
  String get noFamiliesYet;

  /// No description provided for @familyStats.
  ///
  /// In tr, this message translates to:
  /// **'Seviye {level} · {members} üye'**
  String familyStats(int level, int members);

  /// No description provided for @joinAction.
  ///
  /// In tr, this message translates to:
  /// **'Katıl'**
  String get joinAction;

  /// No description provided for @cpTitle.
  ///
  /// In tr, this message translates to:
  /// **'CP'**
  String get cpTitle;

  /// No description provided for @cpEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Aktif CP yok. Sonsuz Bağ hediyesi ile kurulur.'**
  String get cpEmpty;

  /// No description provided for @cpWith.
  ///
  /// In tr, this message translates to:
  /// **'CP: {name}'**
  String cpWith(String name);

  /// No description provided for @startPkAction.
  ///
  /// In tr, this message translates to:
  /// **'PK başlat'**
  String get startPkAction;

  /// No description provided for @leaderboardTitle.
  ///
  /// In tr, this message translates to:
  /// **'Sıralama'**
  String get leaderboardTitle;

  /// No description provided for @leaderboardEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Henüz skor yok.'**
  String get leaderboardEmpty;

  /// No description provided for @wealthDaily.
  ///
  /// In tr, this message translates to:
  /// **'Zenginlik · gün'**
  String get wealthDaily;

  /// No description provided for @wealthWeekly.
  ///
  /// In tr, this message translates to:
  /// **'Zenginlik · hafta'**
  String get wealthWeekly;

  /// No description provided for @popularityDaily.
  ///
  /// In tr, this message translates to:
  /// **'Popülerlik · gün'**
  String get popularityDaily;

  /// No description provided for @popularityWeekly.
  ///
  /// In tr, this message translates to:
  /// **'Popülerlik · hafta'**
  String get popularityWeekly;

  /// No description provided for @roomGamesTitle.
  ///
  /// In tr, this message translates to:
  /// **'Oda oyunları'**
  String get roomGamesTitle;

  /// No description provided for @roomGamesHelp.
  ///
  /// In tr, this message translates to:
  /// **'Zar 4-5 x2, 6 x4 verir. Şans oyunu yüzdeye göre öder.'**
  String get roomGamesHelp;

  /// No description provided for @stakeLabel.
  ///
  /// In tr, this message translates to:
  /// **'Bahis'**
  String get stakeLabel;

  /// No description provided for @diceGame.
  ///
  /// In tr, this message translates to:
  /// **'Zar'**
  String get diceGame;

  /// No description provided for @luckGame.
  ///
  /// In tr, this message translates to:
  /// **'Şans'**
  String get luckGame;

  /// No description provided for @diceResult.
  ///
  /// In tr, this message translates to:
  /// **'Zar {roll} · +{payout} jeton'**
  String diceResult(int roll, int payout);

  /// No description provided for @luckResult.
  ///
  /// In tr, this message translates to:
  /// **'Skor {score} · +{payout} jeton'**
  String luckResult(int score, int payout);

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
  /// **'Sesli odalar açık.'**
  String get roomsComingSoon;

  /// No description provided for @liveRoomsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Canlı odalar'**
  String get liveRoomsTitle;

  /// No description provided for @noRoomsYet.
  ///
  /// In tr, this message translates to:
  /// **'Henüz açık oda yok. İlk odayı sen aç.'**
  String get noRoomsYet;

  /// No description provided for @createRoomTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yeni sesli oda'**
  String get createRoomTitle;

  /// No description provided for @createRoomAction.
  ///
  /// In tr, this message translates to:
  /// **'Oda aç'**
  String get createRoomAction;

  /// No description provided for @roomTitleLabel.
  ///
  /// In tr, this message translates to:
  /// **'Oda adı'**
  String get roomTitleLabel;

  /// No description provided for @roomAnnouncementLabel.
  ///
  /// In tr, this message translates to:
  /// **'Duyuru'**
  String get roomAnnouncementLabel;

  /// No description provided for @seatCountLabel.
  ///
  /// In tr, this message translates to:
  /// **'Koltuk sayısı'**
  String get seatCountLabel;

  /// No description provided for @roomLookLabel.
  ///
  /// In tr, this message translates to:
  /// **'Oda görünümü'**
  String get roomLookLabel;

  /// No description provided for @roomMusicOptional.
  ///
  /// In tr, this message translates to:
  /// **'Müzik bağlantısı (isteğe bağlı)'**
  String get roomMusicOptional;

  /// No description provided for @roomMusicHelp.
  ///
  /// In tr, this message translates to:
  /// **'Boş bırakabilirsin. İleride oda müziği için kullanılır.'**
  String get roomMusicHelp;

  /// No description provided for @changeRoomLook.
  ///
  /// In tr, this message translates to:
  /// **'Görünüm ve müzik'**
  String get changeRoomLook;

  /// No description provided for @bgNight.
  ///
  /// In tr, this message translates to:
  /// **'Gece'**
  String get bgNight;

  /// No description provided for @bgShore.
  ///
  /// In tr, this message translates to:
  /// **'Sahil'**
  String get bgShore;

  /// No description provided for @bgNeon.
  ///
  /// In tr, this message translates to:
  /// **'Neon'**
  String get bgNeon;

  /// No description provided for @bgRose.
  ///
  /// In tr, this message translates to:
  /// **'Gül'**
  String get bgRose;

  /// No description provided for @seatsEight.
  ///
  /// In tr, this message translates to:
  /// **'8 koltuk'**
  String get seatsEight;

  /// No description provided for @seatsTwelve.
  ///
  /// In tr, this message translates to:
  /// **'12 koltuk'**
  String get seatsTwelve;

  /// No description provided for @roomPasswordOptional.
  ///
  /// In tr, this message translates to:
  /// **'Şifre (isteğe bağlı)'**
  String get roomPasswordOptional;

  /// No description provided for @roomPasswordHelp.
  ///
  /// In tr, this message translates to:
  /// **'Boş bırakırsan oda herkese açık olur.'**
  String get roomPasswordHelp;

  /// No description provided for @roomPasswordTitle.
  ///
  /// In tr, this message translates to:
  /// **'Oda şifresi'**
  String get roomPasswordTitle;

  /// No description provided for @joinRoomAction.
  ///
  /// In tr, this message translates to:
  /// **'Odaya gir'**
  String get joinRoomAction;

  /// No description provided for @roomSeatSummary.
  ///
  /// In tr, this message translates to:
  /// **'{count} koltuk'**
  String roomSeatSummary(int count);

  /// No description provided for @roomTitleFallback.
  ///
  /// In tr, this message translates to:
  /// **'Sesli oda'**
  String get roomTitleFallback;

  /// No description provided for @voiceOnMic.
  ///
  /// In tr, this message translates to:
  /// **'Mikrofondasın · gürültü engelleme açık'**
  String get voiceOnMic;

  /// No description provided for @voiceListening.
  ///
  /// In tr, this message translates to:
  /// **'Dinliyorsun'**
  String get voiceListening;

  /// No description provided for @voiceOffline.
  ///
  /// In tr, this message translates to:
  /// **'Ses bağlantısı kapalı'**
  String get voiceOffline;

  /// No description provided for @roomChatHint.
  ///
  /// In tr, this message translates to:
  /// **'Odada yaz…'**
  String get roomChatHint;

  /// No description provided for @sendGiftTitle.
  ///
  /// In tr, this message translates to:
  /// **'Hediye gönder'**
  String get sendGiftTitle;

  /// No description provided for @sendGiftAction.
  ///
  /// In tr, this message translates to:
  /// **'Gönder'**
  String get sendGiftAction;

  /// No description provided for @receiverLabel.
  ///
  /// In tr, this message translates to:
  /// **'Alıcı'**
  String get receiverLabel;

  /// No description provided for @noGiftReceiver.
  ///
  /// In tr, this message translates to:
  /// **'Hediyeyi verecek başka üye yok.'**
  String get noGiftReceiver;

  /// No description provided for @luckyPacketTitle.
  ///
  /// In tr, this message translates to:
  /// **'Şans paketi'**
  String get luckyPacketTitle;

  /// No description provided for @packetCoinsLabel.
  ///
  /// In tr, this message translates to:
  /// **'Toplam jeton'**
  String get packetCoinsLabel;

  /// No description provided for @packetCountLabel.
  ///
  /// In tr, this message translates to:
  /// **'Kaç kişi alsın'**
  String get packetCountLabel;

  /// No description provided for @sendPacketAction.
  ///
  /// In tr, this message translates to:
  /// **'Paketi bırak'**
  String get sendPacketAction;

  /// No description provided for @claimPacketChip.
  ///
  /// In tr, this message translates to:
  /// **'Paket · {left} kaldı'**
  String claimPacketChip(int left);

  /// No description provided for @packetClaimSuccess.
  ///
  /// In tr, this message translates to:
  /// **'{coins} jeton kazandın'**
  String packetClaimSuccess(int coins);

  /// No description provided for @membersTitle.
  ///
  /// In tr, this message translates to:
  /// **'Odada kimler var'**
  String get membersTitle;

  /// No description provided for @roleOwner.
  ///
  /// In tr, this message translates to:
  /// **'Sahip'**
  String get roleOwner;

  /// No description provided for @roleAdmin.
  ///
  /// In tr, this message translates to:
  /// **'Oda admini'**
  String get roleAdmin;

  /// No description provided for @roleMember.
  ///
  /// In tr, this message translates to:
  /// **'Üye'**
  String get roleMember;

  /// No description provided for @makeAdmin.
  ///
  /// In tr, this message translates to:
  /// **'Oda admini yap'**
  String get makeAdmin;

  /// No description provided for @makeMember.
  ///
  /// In tr, this message translates to:
  /// **'Üye yap'**
  String get makeMember;

  /// No description provided for @muteAction.
  ///
  /// In tr, this message translates to:
  /// **'Sustur'**
  String get muteAction;

  /// No description provided for @unmuteAction.
  ///
  /// In tr, this message translates to:
  /// **'Sesi aç'**
  String get unmuteAction;

  /// No description provided for @kickAction.
  ///
  /// In tr, this message translates to:
  /// **'Odadan at'**
  String get kickAction;

  /// No description provided for @banFromRoomAction.
  ///
  /// In tr, this message translates to:
  /// **'Odadan yasakla'**
  String get banFromRoomAction;

  /// No description provided for @setRoomPassword.
  ///
  /// In tr, this message translates to:
  /// **'Şifre koy'**
  String get setRoomPassword;

  /// No description provided for @clearRoomPassword.
  ///
  /// In tr, this message translates to:
  /// **'Şifreyi kaldır'**
  String get clearRoomPassword;

  /// No description provided for @closeRoomAction.
  ///
  /// In tr, this message translates to:
  /// **'Odayı kapat'**
  String get closeRoomAction;

  /// No description provided for @cancelAction.
  ///
  /// In tr, this message translates to:
  /// **'Vazgeç'**
  String get cancelAction;

  /// No description provided for @systemLabel.
  ///
  /// In tr, this message translates to:
  /// **'Sistem'**
  String get systemLabel;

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

  /// No description provided for @coverPhotoLabel.
  ///
  /// In tr, this message translates to:
  /// **'Kapak fotoğrafı'**
  String get coverPhotoLabel;

  /// No description provided for @avatarPhotoLabel.
  ///
  /// In tr, this message translates to:
  /// **'Profil fotoğrafı'**
  String get avatarPhotoLabel;

  /// No description provided for @changeCoverPhoto.
  ///
  /// In tr, this message translates to:
  /// **'Kapak seç'**
  String get changeCoverPhoto;

  /// No description provided for @changeAvatarPhoto.
  ///
  /// In tr, this message translates to:
  /// **'Profil fotoğrafı seç'**
  String get changeAvatarPhoto;

  /// No description provided for @profileIdHelp.
  ///
  /// In tr, this message translates to:
  /// **'Sayısal ID herkese açıktır. Özel kısa numara (lucky id) varsa renkli rozet olarak görünür.'**
  String get profileIdHelp;

  /// No description provided for @partyFab.
  ///
  /// In tr, this message translates to:
  /// **'+ PARTİ'**
  String get partyFab;

  /// No description provided for @popularRoomsTab.
  ///
  /// In tr, this message translates to:
  /// **'Popüler'**
  String get popularRoomsTab;

  /// No description provided for @homeAnnounceBanner.
  ///
  /// In tr, this message translates to:
  /// **'Merhaba {name} · odalara katıl, hediye gönder, zirveye çık'**
  String homeAnnounceBanner(String name);

  /// No description provided for @lockedRoomTag.
  ///
  /// In tr, this message translates to:
  /// **'Kilitli'**
  String get lockedRoomTag;

  /// No description provided for @hubShop.
  ///
  /// In tr, this message translates to:
  /// **'Öğe Dükkanı'**
  String get hubShop;

  /// No description provided for @hubNoble.
  ///
  /// In tr, this message translates to:
  /// **'Noble'**
  String get hubNoble;

  /// No description provided for @hubLevel.
  ///
  /// In tr, this message translates to:
  /// **'Seviye'**
  String get hubLevel;

  /// No description provided for @hubFamily.
  ///
  /// In tr, this message translates to:
  /// **'Aile'**
  String get hubFamily;

  /// No description provided for @hubAchievement.
  ///
  /// In tr, this message translates to:
  /// **'Başarı'**
  String get hubAchievement;

  /// No description provided for @hubGames.
  ///
  /// In tr, this message translates to:
  /// **'Oyun'**
  String get hubGames;

  /// No description provided for @popularGamesTitle.
  ///
  /// In tr, this message translates to:
  /// **'Popüler sosyal oyunlar'**
  String get popularGamesTitle;

  /// No description provided for @gameRoomsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Oyun odası'**
  String get gameRoomsTitle;

  /// No description provided for @waitingLabel.
  ///
  /// In tr, this message translates to:
  /// **'Bekleniyor'**
  String get waitingLabel;

  /// No description provided for @specialIdTitle.
  ///
  /// In tr, this message translates to:
  /// **'Özel ID'**
  String get specialIdTitle;

  /// No description provided for @specialIdCurrent.
  ///
  /// In tr, this message translates to:
  /// **'Şu anki ID’n'**
  String get specialIdCurrent;

  /// No description provided for @specialIdHelp.
  ///
  /// In tr, this message translates to:
  /// **'Normal ID sayısal ve ücretsizdir. Özel ID marketten jetonla alınır (hak ediş / satın alma).'**
  String get specialIdHelp;

  /// No description provided for @specialIdCatalog.
  ///
  /// In tr, this message translates to:
  /// **'Market katalogu'**
  String get specialIdCatalog;

  /// No description provided for @specialIdCustomTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kendi özel ID’ni yaz'**
  String get specialIdCustomTitle;

  /// No description provided for @specialIdCustomHelp.
  ///
  /// In tr, this message translates to:
  /// **'3-8 harf/rakam. Varsayılan fiyat: 100.000.000 jeton.'**
  String get specialIdCustomHelp;

  /// No description provided for @specialIdCustomHint.
  ///
  /// In tr, this message translates to:
  /// **'Özel ID'**
  String get specialIdCustomHint;

  /// No description provided for @specialIdBuyCustom.
  ///
  /// In tr, this message translates to:
  /// **'100M jetonla al'**
  String get specialIdBuyCustom;

  /// No description provided for @specialIdBought.
  ///
  /// In tr, this message translates to:
  /// **'Özel ID alındı'**
  String get specialIdBought;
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
