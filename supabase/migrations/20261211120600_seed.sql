-- Örnek katalog. Fiyatlar jetondur. Elmas payı hediyenin kendi oranıdır.
-- Tekrar çalışırsa aynı kodu günceller, kopya üretmez.

insert into public.gifts (
  code, name_tr, name_en, coin_price, diamond_rate, asset_key, is_fullscreen, sort_order
) values
  ('cay', 'Çay', 'Tea', 10, 0.500, 'tea', false, 10),
  ('gul', 'Gül', 'Rose', 20, 0.500, 'rose', false, 20),
  ('kalp', 'Kalp', 'Heart', 50, 0.500, 'heart', false, 30),
  ('baklava', 'Baklava', 'Baklava', 100, 0.500, 'baklava', false, 40),
  ('tac', 'Taç', 'Crown', 500, 0.600, 'crown', true, 50),
  ('aslan', 'Aslan', 'Lion', 1000, 0.600, 'lion', true, 60),
  ('sonsuz_bag', 'Sonsuz Bağ', 'Eternal Bond', 500, 0.500, 'bond', true, 70)
on conflict (code) do update set
  name_tr = excluded.name_tr,
  name_en = excluded.name_en,
  coin_price = excluded.coin_price,
  diamond_rate = excluded.diamond_rate,
  asset_key = excluded.asset_key,
  is_fullscreen = excluded.is_fullscreen,
  sort_order = excluded.sort_order,
  is_active = true;

insert into public.products (
  code, kind, name_tr, name_en, coin_price, diamond_price, asset_key, lucky_id, sort_order
) values
  ('bubble_klasik', 'bubble', 'Klasik Baloncuk', 'Classic Bubble', 0, 0, 'bubble_classic', null, 10),
  ('bubble_altin', 'bubble', 'Altın Baloncuk', 'Gold Bubble', 100, 0, 'bubble_gold', null, 20),
  ('frame_ay', 'frame', 'Ay Çerçevesi', 'Moon Frame', 400, 0, 'frame_moon', null, 30),
  ('entrance_araba', 'entrance', 'Gece Arabası', 'Night Car', 1500, 0, 'entrance_car', null, 40),
  ('theme_sahil', 'room_theme', 'Sahil', 'Shore', 200, 0, 'theme_shore', null, 50),
  ('id_777', 'lucky_id', 'Özel Numara 777', 'Lucky ID 777', 300, 0, null, '777', 60)
on conflict (code) do update set
  kind = excluded.kind,
  name_tr = excluded.name_tr,
  name_en = excluded.name_en,
  coin_price = excluded.coin_price,
  diamond_price = excluded.diamond_price,
  asset_key = excluded.asset_key,
  lucky_id = excluded.lucky_id,
  sort_order = excluded.sort_order,
  is_active = true;

insert into public.noble_tiers (
  code, name_tr, name_en, rank, coin_price, duration_days, see_visitors, badge_key
) values
  ('sovalye', 'Şövalye', 'Knight', 1, 500, 30, false, 'noble_knight'),
  ('kont', 'Kont', 'Count', 2, 1500, 30, true, 'noble_count')
on conflict (code) do update set
  name_tr = excluded.name_tr,
  name_en = excluded.name_en,
  rank = excluded.rank,
  coin_price = excluded.coin_price,
  duration_days = excluded.duration_days,
  see_visitors = excluded.see_visitors,
  badge_key = excluded.badge_key,
  is_active = true;

insert into public.daily_rewards (day_number, coin_amount) values
  (1, 20),
  (2, 30),
  (3, 40),
  (4, 50),
  (5, 70),
  (6, 100),
  (7, 200)
on conflict (day_number) do update set
  coin_amount = excluded.coin_amount;
