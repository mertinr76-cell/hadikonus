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
      'Canlı odalara gir, mikrofon koltuğuna otur, hediye gönder.';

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
  String get navHome => 'Oda';

  @override
  String get navGames => 'Oyun';

  @override
  String get navSocial => 'Anlar';

  @override
  String get navMall => 'Mağaza';

  @override
  String get navWallet => 'Mesaj';

  @override
  String get navProfile => 'Ben';

  @override
  String get socialTitle => 'Sosyal';

  @override
  String get momentsTab => 'Duvar';

  @override
  String get messagesTab => 'Mesaj';

  @override
  String get familyTab => 'Aile';

  @override
  String get noMomentsYet => 'Henüz paylaşım yok.';

  @override
  String get newMomentTitle => 'Yeni paylaşım';

  @override
  String get momentBodyHint => 'Ne düşünüyorsun?';

  @override
  String get addPhoto => 'Fotoğraf ekle';

  @override
  String get photoSelected => 'Fotoğraf seçildi';

  @override
  String get publishAction => 'Paylaş';

  @override
  String get commentsTitle => 'Yorumlar';

  @override
  String get commentHint => 'Yorum yaz';

  @override
  String get giftAction => 'Hediye';

  @override
  String get giftSent => 'Hediye gönderildi';

  @override
  String get noMessagesYet => 'Henüz özel mesaj yok.';

  @override
  String get newMessageTitle => 'Yeni mesaj';

  @override
  String get searchPeopleHint => 'İsim veya kullanıcı adı ara';

  @override
  String get directMessageTitle => 'Özel mesaj';

  @override
  String get startConversationHint => 'İlk mesajı sen yaz.';

  @override
  String get messageHint => 'Mesaj yaz…';

  @override
  String get voiceNoteLabel => 'Sesli not';

  @override
  String get imageUnavailable => 'Görsel açılamadı';

  @override
  String get createFamilyTitle => 'Aile kur';

  @override
  String get createFamilyAction => 'Aile kur';

  @override
  String get familyNameLabel => 'Aile adı';

  @override
  String get createAction => 'Kur';

  @override
  String get myFamilyTitle => 'Ailem';

  @override
  String get noFamilyYet => 'Henüz bir ailene katılmadın.';

  @override
  String get familiesTitle => 'Aileler';

  @override
  String get noFamiliesYet => 'Henüz aile yok.';

  @override
  String familyStats(int level, int members) {
    return 'Seviye $level · $members üye';
  }

  @override
  String get joinAction => 'Katıl';

  @override
  String get cpTitle => 'CP';

  @override
  String get cpEmpty => 'Aktif CP yok. Sonsuz Bağ hediyesi ile kurulur.';

  @override
  String cpWith(String name) {
    return 'CP: $name';
  }

  @override
  String get startPkAction => 'PK başlat';

  @override
  String get leaderboardTitle => 'Sıralama';

  @override
  String get leaderboardEmpty => 'Henüz skor yok.';

  @override
  String get wealthDaily => 'Zenginlik · gün';

  @override
  String get wealthWeekly => 'Zenginlik · hafta';

  @override
  String get popularityDaily => 'Popülerlik · gün';

  @override
  String get popularityWeekly => 'Popülerlik · hafta';

  @override
  String get roomGamesTitle => 'Oda oyunları';

  @override
  String get roomGamesHelp =>
      'Zar 4-5 x2, 6 x4 verir. Şans oyunu yüzdeye göre öder.';

  @override
  String get stakeLabel => 'Bahis';

  @override
  String get diceGame => 'Zar';

  @override
  String get luckGame => 'Şans';

  @override
  String diceResult(int roll, int payout) {
    return 'Zar $roll · +$payout jeton';
  }

  @override
  String luckResult(int score, int payout) {
    return 'Skor $score · +$payout jeton';
  }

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
  String get roomsComingSoon => 'Sesli odalar açık.';

  @override
  String get liveRoomsTitle => 'Canlı odalar';

  @override
  String get noRoomsYet => 'Henüz açık oda yok. İlk odayı sen aç.';

  @override
  String get createRoomTitle => 'Yeni sesli oda';

  @override
  String get createRoomAction => 'Oda aç';

  @override
  String get roomTitleLabel => 'Oda adı';

  @override
  String get roomAnnouncementLabel => 'Duyuru';

  @override
  String get seatCountLabel => 'Koltuk sayısı';

  @override
  String get roomLookLabel => 'Oda görünümü';

  @override
  String get roomMusicOptional => 'Müzik bağlantısı (isteğe bağlı)';

  @override
  String get roomMusicHelp =>
      'Boş bırakabilirsin. İleride oda müziği için kullanılır.';

  @override
  String get changeRoomLook => 'Görünüm ve müzik';

  @override
  String get bgNight => 'Gece';

  @override
  String get bgShore => 'Sahil';

  @override
  String get bgNeon => 'Neon';

  @override
  String get bgRose => 'Gül';

  @override
  String get seatsEight => '8 koltuk';

  @override
  String get seatsTwelve => '12 koltuk';

  @override
  String get roomPasswordOptional => 'Şifre (isteğe bağlı)';

  @override
  String get roomPasswordHelp => 'Boş bırakırsan oda herkese açık olur.';

  @override
  String get roomPasswordTitle => 'Oda şifresi';

  @override
  String get joinRoomAction => 'Odaya gir';

  @override
  String roomSeatSummary(int count) {
    return '$count koltuk';
  }

  @override
  String get roomTitleFallback => 'Sesli oda';

  @override
  String get voiceOnMic => 'Mikrofondasın · gürültü engelleme açık';

  @override
  String get voiceListening => 'Dinliyorsun';

  @override
  String get voiceOffline => 'Ses bağlantısı kapalı';

  @override
  String get roomChatHint => 'Odada yaz…';

  @override
  String get sendGiftTitle => 'Hediye gönder';

  @override
  String get sendGiftAction => 'Gönder';

  @override
  String get receiverLabel => 'Alıcı';

  @override
  String get noGiftReceiver => 'Hediyeyi verecek başka üye yok.';

  @override
  String get luckyPacketTitle => 'Şans paketi';

  @override
  String get packetCoinsLabel => 'Toplam jeton';

  @override
  String get packetCountLabel => 'Kaç kişi alsın';

  @override
  String get sendPacketAction => 'Paketi bırak';

  @override
  String claimPacketChip(int left) {
    return 'Paket · $left kaldı';
  }

  @override
  String packetClaimSuccess(int coins) {
    return '$coins jeton kazandın';
  }

  @override
  String get membersTitle => 'Odada kimler var';

  @override
  String get roleOwner => 'Sahip';

  @override
  String get roleAdmin => 'Oda admini';

  @override
  String get roleMember => 'Üye';

  @override
  String get makeAdmin => 'Oda admini yap';

  @override
  String get makeMember => 'Üye yap';

  @override
  String get muteAction => 'Sustur';

  @override
  String get unmuteAction => 'Sesi aç';

  @override
  String get kickAction => 'Odadan at';

  @override
  String get banFromRoomAction => 'Odadan yasakla';

  @override
  String get setRoomPassword => 'Şifre koy';

  @override
  String get clearRoomPassword => 'Şifreyi kaldır';

  @override
  String get closeRoomAction => 'Odayı kapat';

  @override
  String get cancelAction => 'Vazgeç';

  @override
  String get systemLabel => 'Sistem';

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

  @override
  String get coverPhotoLabel => 'Kapak fotoğrafı';

  @override
  String get avatarPhotoLabel => 'Profil fotoğrafı';

  @override
  String get changeCoverPhoto => 'Kapak seç';

  @override
  String get changeAvatarPhoto => 'Profil fotoğrafı seç';

  @override
  String get profileIdHelp =>
      'Sayısal ID herkese açıktır. Özel kısa numara (lucky id) varsa renkli rozet olarak görünür.';

  @override
  String get partyFab => '+ PARTİ';

  @override
  String get popularRoomsTab => 'Popüler';

  @override
  String homeAnnounceBanner(String name) {
    return 'Merhaba $name · odalara katıl, hediye gönder, zirveye çık';
  }

  @override
  String get lockedRoomTag => 'Kilitli';

  @override
  String get hubShop => 'Öğe Dükkanı';

  @override
  String get hubNoble => 'Noble';

  @override
  String get hubLevel => 'Seviye';

  @override
  String get hubFamily => 'Aile';

  @override
  String get hubAchievement => 'Başarı';

  @override
  String get hubGames => 'Oyun';

  @override
  String get popularGamesTitle => 'Popüler sosyal oyunlar';

  @override
  String get gameRoomsTitle => 'Oyun odası';

  @override
  String get waitingLabel => 'Bekleniyor';

  @override
  String get specialIdTitle => 'Özel ID';

  @override
  String get specialIdCurrent => 'Şu anki ID’n';

  @override
  String get specialIdHelp =>
      'Normal ID sayısal ve ücretsizdir. Özel ID marketten jetonla alınır (hak ediş / satın alma).';

  @override
  String get specialIdCatalog => 'Market katalogu';

  @override
  String get specialIdCustomTitle => 'Kendi özel ID’ni yaz';

  @override
  String get specialIdCustomHelp =>
      '3-8 harf/rakam. Varsayılan fiyat: 100.000.000 jeton.';

  @override
  String get specialIdCustomHint => 'Özel ID';

  @override
  String get specialIdBuyCustom => '100M jetonla al';

  @override
  String get specialIdBought => 'Özel ID alındı';
}
