# Veritabanı

Bütün kalıcı bilgiler Supabase içindeki Postgres veritabanındadır. Tablolar `supabase/migrations` klasöründeki dosyalarda, sırayla kurulur.

Ajans tablosu yoktur. Platformda iki rol vardır: üye ve süper yönetici. Oda içindeki sahip ve oda admini ayrı bir yetkidir; onlar yalnızca kendi odalarını yönetir.

## İnsanlar

- **profiles** — Üyenin kartı. Ad, kullanıcı adı, fotoğraf, seviye, yasak durumu, özel kısa numara ve takılı süs eşyaları burada durur. Kart, giriş hesabına bağlıdır. Hesap açılınca kart ve cüzdan kendiliğinden oluşur.
- **user_devices** — Telefonun kimliği. Bir cihaz yasaklanınca aynı telefonla açılan yeni hesap da giremez.
- **follows** — Takip. Karşı tarafın onayı gerekmez.
- **friendships** — Arkadaşlık isteği ve kabul.
- **blocks** — Engel. Engellenen kişi özel mesaj gönderemez.
- **profile_visits** — Profili kim ziyaret etti. Listeyi yalnızca ziyaretçi ayrıcalığı olan soylu üye görür.

## Para

İki para vardır.

- **Jeton**, satın alınan paradır. Hediye, mağaza, soyluluk ve şans paketi bununla ödenir.
- **Elmas**, hediye alınca kazanılır. Elmas jetona çevrilebilir. Varsayılan kur: 10 elmas = 1 jeton. Artan elmas cüzdanda kalır. Kur `economy_settings` tablosundaki tek satırdadır.

- **wallets** — Her üyenin jeton ve elmas bakiyesi. Sıfırın altına inemez. Üye bu tabloyu elle değiştiremez.
- **wallet_transactions** — Her hareketin günlüğü: kim, ne kadar, neden, işlemden sonra kalan. Silinerek tarih değiştirilmez.

Hediye gönderimi tek işlemde yapılır: gönderenin jetonu düşer, alıcının elması artar, hediye kaydı ve iki günlük satırı birlikte yazılır. Para yetmezse hiçbir şey değişmez.

## Mağaza ve soyluluk

- **products** — Baloncuk, avatar çerçevesi, odaya giriş efekti, oda teması ve özel kısa numara.
- **user_inventory** — Üyenin sahip olduğu ürünler.
- **noble_tiers** — Şövalye ve Kont gibi soylu kademeleri. Kont, profil ziyaretçilerini görebilir.
- **user_nobles** — Üyenin yürürlükteki soyluluk kartı ve bitiş tarihi.
- **daily_rewards** / **daily_checkins** — 7 günlük giriş ödülü. Gün kaçırılırsa seri başa döner. Aynı gün iki kez alınamaz.

## Odalar

- **rooms** — Odanın adı, kapağı, duyurusu, 8 veya 12 koltuğu, şifresi, arka planı ve müziği. Şifre düz yazılmaz. Üye şifrenin şifrelenmiş halini de okuyamaz. Liste için `rooms_public` görünümü kullanılır.
- **room_members** — Odadaki kişiler ve yetkileri: sahip, oda admini, üye. Oda adminini yalnızca oda sahibi atar.
- **mic_seats** — Mikrofon koltukları. Koltuk kilitlenebilir. Bir kişi aynı odada tek koltuğa oturur.
- **room_messages** — Oda sohbeti. Yazı, resim, ses kaydı, hediye ve sistem satırı. Baloncuk, mesajın gönderildiği andaki tasarımı hatırlar.

## Hediyeler, şans paketi ve PK

- **gifts** — Hediye kataloğu ve jeton fiyatı. Alıcının kazanacağı elmas, hediyenin kendi oranına göredir. Çoğu hediyede oran yarı yarıyadır.
- **gift_transactions** — Gönderilmiş hediye. Odada, duvarda veya doğrudan profile gidebilir. `sonsuz_bag` kodlu hediye aynı anda CP bağı kurar.
- **lucky_packets** / **lucky_packet_claims** — Şans paketi. Jeton önce gönderenden düşer, odadakiler paylaşır. Süre dolunca kalan jeton gönderene döner. Toplam, gönderilen tutarı aşamaz.
- **pk_matches** — Süreli kırmızı/mavi yarış. Skoru üye elle yazamaz.

## Sosyal

- **dm_threads** / **dm_messages** — İki kişi arasındaki özel sohbet. Yazı, resim veya ses kaydı. Başkası bu satırları göremez.
- **moments**, **moment_likes**, **moment_comments** — Sosyal duvar. Fotoğraf, yazı veya ses.
- **families** / **family_members** — Aile. Bir üye tek ailede olur.
- **cp_bonds** — İki üye arasındaki partner bağı. Bir kişinin aynı anda tek aktif bağı olabilir.
- **room_game_rounds** — Zar ve şans oyunu turları. 5. aşamaya kadar bu tabloya üye yazamaz.

## Düzen

- **reports** — Şikayet. Üye açar, süper yönetici sonuçlandırır.
- **bans** — Hesap, cihaz veya tek oda yasağı. Süreli ya da kalıcı.
- **admin_audit_log** — Süper yöneticinin para, yasak, soyluluk ve özel numara işlemlerinin günlüğü.

## Kim neyi görür

- Süper yönetici her şeyi görür ve yönetim fonksiyonlarını çalıştırır.
- Üye kendi cüzdanını, kendi günlüğünü, kendi özel mesajını ve kendi envanterini görür.
- Herkes açık oda listesini, hediye kataloğunu, mağazayı ve soylu rozetlerini görebilir.
- Başkasının cüzdanı kapalıdır. Bu kural veritabanında durur; uygulama unutsa bile satır gizlenir.

## Dosyalar ve depolama

Profil fotoğrafı, oda kapağı, duvar paylaşımı, özel mesajdaki ses ve resim ile hediye görselleri Supabase Storage kovalarında duracak: `avatars`, `room-covers`, `moments`, `messages`, `gifts`. Kovalar, Supabase projesi bu migration'ları çalıştırınca kendiliğinden açılır.

Canlı güncellenecek tablolar (oda sohbeti, koltuk, üye, şans paketi, PK, duvar) Supabase'in anlık yayın listesine eklenir. Yerel Postgres'te bu yayın yoktur; orada adım sessizce geçilir.

## İlk süper yönetici

Kendine bir hesap açtıktan sonra Supabase SQL ekranında, kendi üye numaranla şunu çalıştır:

```sql
update public.profiles
set role = 'super_admin'
where id = 'BURAYA_UYE_NUMARASI';
```

Üye numarası, Authentication bölümündeki kullanıcının uzun kimliğidir.
