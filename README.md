# HadiKonuş! Sesli Sohbet

İnsanların canlı sesli odalarda konuştuğu, hediye gönderdiği ve arkadaşlık kurduğu bir uygulama. Ajans yok. Üyeleri, odaları, hediyeleri ve parayı sen yöneteceksin. Yönetim ekranı bilgisayardan açılan web panelidir (`apps/admin`).

Şu an **6. aşama** hazır:

- Uygulama açılır; gündüz/gece görünümü ayarlardan değişir.
- E-posta ile kayıt ve giriş.
- Ana sayfa, sosyal, mağaza, cüzdan, profil.
- Günlük ödül, ürün/soyluluk satın alma, elması jetona çevirme.
- Canlı sesli odalar: 8/12 koltuk, şifre, admin, hediye, şans paketi, PK, oyunlar.
- Özel mesaj (yazı/resim/ses), sosyal duvar, aile, CP.
- Sıralamalar: günlük/haftalık zenginlik ve popülerlik.
- Agora ses (mobil) ve gürültü engelleme.
- Web süper yönetici paneli: üye, oda, hediye/ürün, işlem günlüğü.
- Veritabanı canlı Supabase projesine uygulanmıştır.

Yol haritası: [docs/plan.md](docs/plan.md). Tablolar: [docs/database.md](docs/database.md).  
Görsel dil / Falla referans notu: [docs/falla_reference.md](docs/falla_reference.md).

## Bilgisayarında olması gereken

[Flutter](https://docs.flutter.dev/get-started/install) kurulu olmalı. Android telefon veya Android emülatör, uygulamayı görmek için yeter. iPhone derlemesi için Mac ve Xcode gerekir; kod her iki telefon için de aynıdır.

Kurulumdan sonra terminalde şunu yaz. Sürüm satırı görünüyorsa Flutter hazırdır:

```bash
flutter doctor
```

## Uygulamayı açmak

Proje klasöründe:

```bash
flutter pub get
flutter run
```

İstersen (`.env` anahtarlarını derlemeye ekler):

```bash
bash scripts/run.sh
```

Web tarayıcıda denemek için:

```bash
bash scripts/run_web.sh
```

Sonra `http://localhost:8080` aç.

`.env` dosyası yoksa uygulama yine açılır. Ana sayfada sunucunun henüz bağlı olmadığı yazar. Bu normaldir.

## Supabase bağlamak

Supabase, üyelerin ve odaların tutulduğu yerdir. Hesap ücretsiz açılabilir.

1. [supabase.com](https://supabase.com) adresinden proje oluştur. Bölge olarak Avrupa'ya yakın bir yer seç.
2. Soldan **Project Settings**, oradan **API** bölümünü aç.
3. **Project URL** değerini kopyala.
4. **anon** veya **publishable** yazan anahtarı kopyala. Bu, telefon uygulamasının kullanacağı genel anahtardır.
5. **service_role** veya **secret** yazan anahtarı kopyalama. O anahtar her kapıyı açar. Telefona ve bu dosyaya yazılmaz.
6. Proje klasöründe örnek dosyayı kopyala:

```bash
cp .env.example .env
```

7. `.env` içine adres ve anahtarı yapıştır. Tırnak kullanma:

```text
SUPABASE_URL=https://abcdefgh.supabase.co
SUPABASE_ANON_KEY=buraya-anon-anahtar
AGORA_APP_ID=
```

8. Tabloları kur. Supabase panelinde **SQL Editor** aç. `supabase/migrations` klasöründeki dosyaları **dosya adına göre** tek tek yapıştırıp çalıştır. Sıra şudur:

1. `20261211120000_foundation.sql`
2. `20261211120100_people_and_money.sql`
3. `20261211120200_rooms.sql`
4. `20261211120300_social.sql`
5. `20261211120400_functions.sql`
6. `20261211120500_rls.sql`
7. `20261211120600_seed.sql`
8. `20261211120700_room_moderation.sql`
9. `20261211120800_finish_pk.sql`
10. `20261211120900_room_games.sql`
11. `20261211121000_profile_media_and_ids.sql`
12. `20261211121100_storage_profile_upload_fix.sql`
13. `20261211121200_special_id_market.sql`

7. dosya çay, gül, baklava gibi hediyeleri, bir altın baloncuğu, Şövalye ve Kont kademelerini ve 7 günlük ödülü ekler. 8. dosya oda atma, susturma, yasak ve odayı kapatma fonksiyonlarını ekler. 9. dosya PK bitirme fonksiyonunu ekler. 10. dosya zar/şans oyununu ekler.

Bilgisayarında Supabase komut aracı varsa, aynı iş `supabase link` ardından `supabase db push` ile de olur. Araç ayarı `supabase/config.toml` içindedir.

9. Uygulamayı yeniden aç:

```bash
bash scripts/run.sh
```

Ana sayfada "Sunucu ayarları hazır" yazmalıdır.

## İlk süper yönetici

Uygulamada hesap açma ekranı 2. aşamadadır. O gelene kadar Supabase panelinden **Authentication → Users → Add user** ile kendine bir e-posta hesabı aç. Sonra o kullanıcının uzun kimliğini kopyala ve SQL Editor'de çalıştır:

```sql
update public.profiles
set role = 'super_admin'
where id = 'BURAYA_UYE_NUMARASI';
```

Hesap açılınca profil ve boş cüzdan kendiliğinden oluşur.

## Ses (Agora)

Agora hesabından **App ID** alınca `.env` dosyasındaki `AGORA_APP_ID` satırına yaz. Mobilde odaya girince ses ve gürültü engelleme açılır.

## Yönetim paneli

```bash
cd apps/admin
cp .env.example .env.local
# NEXT_PUBLIC_SUPABASE_URL ve NEXT_PUBLIC_SUPABASE_ANON_KEY yaz
npm install
npm run dev
```

Ayrıntı: [apps/admin/README.md](apps/admin/README.md). Giriş için hesabın `super_admin` olmalı (yukarıdaki SQL).

## Klasörler

- `lib/core` — tema, sayfa yolları, sunucu bağlantısı.
- `lib/features` — giriş, oda, profil, cüzdan, hediye, mağaza, sosyal, mesaj, aile, oyun.
- `supabase/migrations` — veritabanı.
- `apps/admin` — web süper yönetici paneli.
- `docs` — yol haritası ve tablo anlatımı.

## Kontrol

Geliştirme makinesinde şunlar çalışmalıdır:

```bash
flutter pub get
flutter analyze
flutter test
```

Veritabanı dosyaları yerel Postgres'te `bash scripts/verify_db.sh` ile denenir. Bu, hediye, mağaza, şans paketi, oda şifresi ve cüzdan gizliliğini kontrol eder.

## Sık takılan yerler

- Uygulama "sunucu henüz bağlanmadı" diyorsa `.env` eksiktir ya da içinde hâlâ `YOUR_` yazıyordur.
- "Bağlantı kurulamadı" diyorsa adres `https://` ile başlamıyordur veya anahtar yanlış kopyalanmıştır.
- SQL dosyası hata verirse bir öncekini atlamış olabilirsin. Sırayı bozma.
- `service_role` anahtarını uygulamaya yazdıysan onu panelden yenile ve `.env` dosyasından sil.
