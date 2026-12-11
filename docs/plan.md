# HadiKonuş yol haritası

Ajans yok. Üyeler, odalar, hediyeler ve para doğrudan senin kontrolündedir. Sen süper yöneticisin. Yönetim ekranı telefon uygulamasında değil, bilgisayardan açılan bir web panelinde olacak.

Uygulama Android ve iPhone için tek kodla yazılıyor (Flutter). Veriler Supabase'te duruyor. Ses Agora ile bağlanır; gürültü engelleme açıktır. Yönetim paneli `apps/admin` altındadır.

Altı aşama tamamlandı. İyileştirmeler (oda görünümü, cihaz yasağı, ekonomi kuru) aynı depoda sürer.

## Aşama 1 — Temel (bitti)

Uygulama açılır. Gündüz ve gece görünümü ayarlardan değişir, telefon hatırlar. Veritabanında sonraki bütün işlerin rafları hazırdır.

## Aşama 2 — Giriş, profil, mağaza (bitti)

Üye e-posta ile hesap açar. Profilini düzenler. Jeton ve elmas cüzdanını görür. Mağazadan baloncuk, çerçeve, giriş efekti ve özel numara alır. Soylu olur. Her gün giriş ödülünü alır.

## Aşama 3 — Sesli oda (bitti)

8 veya 12 koltuklu oda. Şifre, koltuk kilidi, sessize alma, odadan atma ve oda yasağı. Oda sahibi oda admini atar. Hediye tam ekran gider. Şans paketi odada paylaşılır. Agora ile ses açılır, gürültü engelleme bu aşamada devreye girer.

## Aşama 4 — Sohbet, duvar, PK, aile (bitti)

Özel mesaj: yazı, resim ve ses kaydı. Satın alınan baloncuk hem özel mesajda hem odada görünür. Sosyal duvarda fotoğraf, yazı ve ses paylaşılır; beğeni, yorum ve hediye olur. Odada süreli PK ve skor çubuğu açılır. Aile kurulur. Özel hediye ile CP bağı kurulur.

## Aşama 5 — Oyunlar ve sıralamalar (bitti)

Oda içinde zar ve şans oyunu. Günlük ve haftalık zenginlik ile popülerlik listeleri ekrana gelir. Listelerin hesabı veritabanında hazır; bu aşama onları gösterir ve oyunu bağlar.

## Aşama 6 — Web süper yönetici paneli (bitti)

Bilgisayardan açılan panel. Üye ve cihaz yasaklama, oda kapatma, jeton ekleme, soyluluk ve özel numara tanımlama, yeni hediye ve fiyat ekleme. Her işlem günlüğe yazılır.

Panel: `apps/admin` (Next.js). Süper yönetici oturumuyla çalışır; `service_role` istemciye konmaz.
