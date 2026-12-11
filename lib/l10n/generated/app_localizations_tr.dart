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
  String get homeBody =>
      'Canlı odalar birazdan açılacak. Şimdilik görünümü ayarlardan değiştirebilirsin.';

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
}
