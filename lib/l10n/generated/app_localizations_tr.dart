// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appName => 'HadiKonuş';

  @override
  String get appTagline => 'Sesli Sohbet';

  @override
  String get splashLoading => 'Hazırlanıyor';

  @override
  String get homeTitle => 'Ana sayfa';

  @override
  String get homeWelcome => 'Hoş geldin';

  @override
  String homeHello(String name) {
    return 'Merhaba $name';
  }

  @override
  String get homeBody =>
      'Canlı odalar sıradaki aşamada. Günlük ödülünü alabilir, mağazaya bakabilirsin.';

  @override
  String get openSettings => 'Görünüm ayarları';

  @override
  String get settingsTitle => 'Ayarlar';

  @override
  String get themeTitle => 'Görünüm';

  @override
  String get themeHelp => 'Seçimin bu telefonda hatırlanır.';

  @override
  String get themeSystem => 'Sistem';

  @override
  String get themeLight => 'Gündüz';

  @override
  String get themeDark => 'Gece';

  @override
  String get serverReady => 'Sunucu ayarları hazır.';

  @override
  String get serverMissing =>
      'Sunucu henüz bağlanmadı. Bağlamak için proje notundaki adımları izle.';

  @override
  String get serverFailed =>
      'Sunucu ayarları var ama bağlantı kurulamadı. Adresi ve anahtarı kontrol et.';

  @override
  String get voiceWaiting => 'Sesli oda sıradaki aşamada açılacak.';

  @override
  String get voiceReady =>
      'Ses anahtarı hazır. Odalar sıradaki aşamada açılacak.';

  @override
  String get loginTitle => 'Hesabına giriş yap';

  @override
  String get signupTitle => 'Hesap oluştur';

  @override
  String get emailLabel => 'E-posta';

  @override
  String get passwordLabel => 'Şifre';

  @override
  String get passwordHint =>
      'En az 8 karakter, büyük harf ve özel karakter önerilir';

  @override
  String get displayNameLabel => 'Görünen ad';

  @override
  String get usernameLabel => 'Kullanıcı adı';

  @override
  String get bioLabel => 'Hakkında';

  @override
  String get emailInvalid => 'Geçerli bir e-posta yaz';

  @override
  String get passwordTooShort => 'Şifre en az 8 karakter olmalı';

  @override
  String get requiredField => 'Bu alan zorunlu';

  @override
  String get loginAction => 'Giriş yap';

  @override
  String get signupAction => 'Kayıt ol';

  @override
  String get goToSignup => 'Hesabın yok mu? Kayıt ol';

  @override
  String get goToLogin => 'Zaten hesabın var mı? Giriş yap';

  @override
  String get pleaseWait => 'Lütfen bekle';

  @override
  String get checkEmail =>
      'Mailine onay linki gönderildi. Onaylayıp giriş yap.';

  @override
  String get navHome => 'Ana';

  @override
  String get navMall => 'Mağaza';

  @override
  String get navWallet => 'Cüzdan';

  @override
  String get navProfile => 'Profil';

  @override
  String get coinsLabel => 'Jeton';

  @override
  String get diamondsLabel => 'Elmas';

  @override
  String get claimDailyReward => 'Günlük ödülü al';

  @override
  String dailyRewardSuccess(int coins) {
    return '$coins jeton kazandın';
  }

  @override
  String get roomsComingSoon => 'Sesli odalar 3. aşamada açılacak.';

  @override
  String get mallTitle => 'Mağaza';

  @override
  String get mallProducts => 'Ürünler';

  @override
  String get nobleTitle => 'Soylu';

  @override
  String get buyAction => 'Al';

  @override
  String get ownedLabel => 'Sende var';

  @override
  String get freeLabel => 'Ücretsiz';

  @override
  String get purchaseSuccess => 'Satın alındı';

  @override
  String get nobleSuccess => 'Soylu kartın aktif';

  @override
  String get daysLabel => 'gün';

  @override
  String get seeVisitorsPerk => 'Ziyaretçileri gör';

  @override
  String get kindBubble => 'Baloncuk';

  @override
  String get kindFrame => 'Çerçeve';

  @override
  String get kindEntrance => 'Giriş efekti';

  @override
  String get kindTheme => 'Oda teması';

  @override
  String get kindLuckyId => 'Özel numara';

  @override
  String get walletTitle => 'Cüzdan';

  @override
  String get convertTitle => 'Elması jetona çevir';

  @override
  String get convertHelp =>
      'Varsayılan kur: 10 elmas ≈ 1 jeton. Artan elmas cüzdanda kalır.';

  @override
  String get convertAction => 'Çevir';

  @override
  String convertSuccess(int coins) {
    return '$coins jeton hesabına geçti';
  }

  @override
  String get invalidAmount => 'Geçerli bir miktar yaz';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileMissing => 'Profil bulunamadı';

  @override
  String get editProfile => 'Profili düzenle';

  @override
  String get saveAction => 'Kaydet';

  @override
  String get signOut => 'Çıkış yap';

  @override
  String get levelLabel => 'Seviye';

  @override
  String get luckyIdLabel => 'Özel numara';
}
