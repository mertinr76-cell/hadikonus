-- Çanta / sohbet balonu / çerçeve kataloğunu genişlet (kayıttaki vitrin).

insert into public.products (
  code, kind, name_tr, name_en, coin_price, diamond_price, asset_key, lucky_id, sort_order, is_active
) values
  ('bubble_neon', 'bubble', 'Neon Baloncuk', 'Neon Bubble', 180, 0, 'bubble_neon', null, 21, true),
  ('bubble_pembe', 'bubble', 'Pembe Baloncuk', 'Pink Bubble', 150, 0, 'bubble_pink', null, 22, true),
  ('bubble_buz', 'bubble', 'Buz Baloncuk', 'Ice Bubble', 220, 0, 'bubble_ice', null, 23, true),
  ('bubble_gokkusagi', 'bubble', 'Gökkuşağı Baloncuk', 'Rainbow Bubble', 350, 0, 'bubble_rainbow', null, 24, true),
  ('frame_altin', 'frame', 'Altın Çerçeve', 'Gold Frame', 500, 0, 'frame_gold', null, 31, true),
  ('frame_neon', 'frame', 'Neon Çerçeve', 'Neon Frame', 650, 0, 'frame_neon', null, 32, true),
  ('frame_cp', 'frame', 'CP Çerçevesi', 'CP Frame', 800, 0, 'frame_cp', null, 33, true),
  ('entrance_jet', 'entrance', 'Jet Giriş', 'Jet Entrance', 2200, 0, 'entrance_jet', null, 41, true)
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
