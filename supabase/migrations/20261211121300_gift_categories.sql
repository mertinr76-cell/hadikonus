-- Hediye kategorileri (Falla paneli: Hediye / Yakın İlişki / Etkinlik / Ülke).

alter table public.gifts
  add column if not exists category text not null default 'gift';

alter table public.gifts drop constraint if exists gifts_price_positive;
alter table public.gifts
  add constraint gifts_price_positive check (coin_price > 0 and coin_price <= 100000000);

alter table public.gifts drop constraint if exists gifts_category_check;
alter table public.gifts
  add constraint gifts_category_check check (
    category in ('gift', 'relationship', 'event', 'country')
  );

update public.gifts set category = 'gift' where category is null or category = '';

insert into public.gifts (
  code, name_tr, name_en, coin_price, diamond_rate, asset_key, is_fullscreen, sort_order, category
) values
  ('cay', 'Çay', 'Tea', 10, 0.50, 'tea', false, 10, 'gift'),
  ('gul', 'Gül', 'Rose', 20, 0.50, 'rose', false, 20, 'gift'),
  ('kalp', 'Kalp', 'Heart', 50, 0.50, 'heart', false, 30, 'gift'),
  ('kahve', 'Kahve', 'Coffee', 300, 0.50, 'coffee', false, 35, 'gift'),
  ('parfum', 'Parfüm', 'Perfume', 1000, 0.50, 'perfume', false, 40, 'gift'),
  ('sampanya', 'Şampanya', 'Champagne', 7777, 0.55, 'champagne', false, 45, 'gift'),
  ('lambo', 'Lamborghini', 'Lamborghini', 6666, 0.55, 'lambo', true, 50, 'gift'),
  ('ferrari', 'Ferrari', 'Ferrari', 6999, 0.55, 'ferrari', true, 55, 'gift'),
  ('helikopter', 'Helikopter', 'Helicopter', 6999, 0.55, 'heli', true, 60, 'gift'),
  ('roket', 'Roket', 'Rocket', 8888, 0.55, 'rocket', true, 65, 'gift'),
  ('ucak', 'Uçak', 'Jet', 9999, 0.55, 'jet', true, 70, 'gift'),
  ('yat', 'Lüks Yat', 'Yacht', 19999, 0.60, 'yacht', true, 75, 'gift'),
  ('kale', 'Işıltılı Kale', 'Castle', 200000, 0.60, 'castle', true, 80, 'gift'),
  ('ask_oku', 'Aşk Oku', 'Cupid Arrow', 50000, 0.50, 'cupid', true, 10, 'relationship'),
  ('guls_denizi', 'Gül Denizi', 'Sea of Roses', 50000, 0.50, 'roses', true, 20, 'relationship'),
  ('sonsuz_ask', 'Sonsuz Aşk', 'Eternal Love', 99999, 0.55, 'eternal', true, 30, 'relationship'),
  ('yuzuk', 'Yüzük', 'Ring', 20000, 0.50, 'ring', false, 40, 'relationship'),
  ('evlen', 'Evlen', 'Marry', 49999, 0.55, 'marry', true, 50, 'relationship'),
  ('kugu', 'Kuğu Aşkı', 'Swan Love', 30000, 0.50, 'swan', true, 60, 'relationship'),
  ('cp_kalp', 'Kalp Gönder', 'Send Heart', 88, 0.50, 'cp_heart', false, 70, 'relationship'),
  ('parti_bilet', 'Parti Bileti', 'Party Ticket', 500, 0.50, 'ticket', false, 10, 'event'),
  ('ayicik', 'Sevimli Ayı', 'Cute Bear', 10000, 0.50, 'bear', false, 20, 'event'),
  ('haftalik_yildiz', 'Haftalık Yıldız', 'Weekly Star', 3777, 0.50, 'star', false, 30, 'event'),
  ('oyuncak_parti', 'Oyuncak Parti', 'Toy Party', 1000000, 0.55, 'toy_party', true, 40, 'event'),
  ('ayasofya', 'Ayasofya', 'Hagia Sophia', 4999, 0.50, 'ayasofya', false, 10, 'country'),
  ('kiz_kulesi', 'Kız Kulesi', 'Maiden Tower', 5000, 0.50, 'maiden', false, 20, 'country'),
  ('bayterek', 'Bayterek', 'Bayterek', 5000, 0.50, 'bayterek', false, 30, 'country'),
  ('samarkand', 'SAMARQAND', 'Samarkand', 2999, 0.50, 'samarkand', false, 40, 'country')
on conflict (code) do update set
  name_tr = excluded.name_tr,
  name_en = excluded.name_en,
  coin_price = excluded.coin_price,
  diamond_rate = excluded.diamond_rate,
  asset_key = excluded.asset_key,
  is_fullscreen = excluded.is_fullscreen,
  sort_order = excluded.sort_order,
  category = excluded.category,
  is_active = true;
