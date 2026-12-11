# HadiKonuş Süper Yönetici Paneli

Next.js web paneli. Üye yasaklama, jeton ekleme, oda kapatma, hediye ekleme ve işlem günlüğü buradan yapılır.

Telefon uygulamasına `service_role` anahtarı konmaz. Panel, Supabase’te `super_admin` rolündeki hesabın oturumuyla çalışır.

## Kurulum

```bash
cd apps/admin
cp .env.example .env.local
```

`.env.local` içine mobil uygulamadakiyle aynı `SUPABASE_URL` ve `anon/publishable` anahtarı yaz:

```text
NEXT_PUBLIC_SUPABASE_URL=https://....supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=...
```

```bash
npm install
npm run dev
```

Tarayıcıda `http://localhost:3000/login` aç. Önce bir kullanıcıyı SQL ile süper yönetici yap:

```sql
update public.profiles
set role = 'super_admin'
where id = '<user-uuid>';
```

## Sayfalar

- `/dashboard` özet
- `/users` jeton, soyluluk, özel numara, hesap yasağı
- `/bans` cihaz yasağı ve aktif yasak listesi
- `/rooms` oda kapatma
- `/catalog` hediye ekleme / aktif-pasif
- `/settings` elmas→jeton kuru
- `/audit` işlem günlüğü
