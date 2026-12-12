-- Mik düzenleri (5 / 5+5 / 10+10 / taht+10) ve zengin hediye kataloğu.
-- Taht düzeni ilk açılışta 7000 jeton.

alter table public.rooms
  add column if not exists display_id bigint;

alter table public.rooms
  add column if not exists mic_layout text not null default 'ten';

alter table public.rooms
  add column if not exists throne_unlocked boolean not null default false;

-- Önce temizle; her sahibin en yeni aktif odasına public_id yaz.
update public.rooms set display_id = null where display_id is not null;

update public.rooms r
set display_id = p.public_id
from public.profiles p
where r.owner_id = p.id
  and r.id = (
    select r2.id
    from public.rooms r2
    where r2.owner_id = r.owner_id
    order by r2.is_active desc, r2.created_at desc
    limit 1
  );

drop index if exists rooms_display_id_uidx;
create unique index rooms_display_id_uidx
  on public.rooms (display_id)
  where display_id is not null;

alter table public.rooms drop constraint if exists rooms_seat_count;
alter table public.rooms
  add constraint rooms_seat_count check (mic_seat_count in (5, 8, 10, 12, 20));

alter table public.rooms drop constraint if exists rooms_mic_layout_check;
alter table public.rooms
  add constraint rooms_mic_layout_check check (
    mic_layout in ('five', 'ten', 'twenty', 'throne')
  );

alter table public.mic_seats drop constraint if exists mic_seats_index_range;
alter table public.mic_seats
  add constraint mic_seats_index_range check (seat_index >= 0 and seat_index < 20);

create or replace function public._seat_count_for_layout(p_layout text)
returns integer
language sql
immutable
as $$
  select case p_layout
    when 'five' then 5
    when 'ten' then 10
    when 'twenty' then 20
    when 'throne' then 12
    else 10
  end;
$$;

create or replace function public._resize_room_seats(p_room_id uuid, p_count integer)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  -- Fazla koltukları boşaltıp sil.
  update public.mic_seats
    set user_id = null
    where room_id = p_room_id and seat_index >= p_count;

  delete from public.mic_seats
    where room_id = p_room_id and seat_index >= p_count;

  insert into public.mic_seats (room_id, seat_index)
  select p_room_id, g.seat
  from generate_series(0, p_count - 1) as g (seat)
  on conflict (room_id, seat_index) do nothing;
end;
$$;

create or replace function public.set_room_mic_layout(
  p_room_id uuid,
  p_layout text
)
returns public.rooms
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_room public.rooms%rowtype;
  v_count integer;
  v_price constant bigint := 7000;
begin
  if v_uid is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if p_layout not in ('five', 'ten', 'twenty', 'throne') then
    raise exception 'Geçersiz mik düzeni' using errcode = '23514';
  end if;

  select * into v_room from public.rooms where id = p_room_id for update;
  if not found then
    raise exception 'Oda bulunamadı' using errcode = 'P0002';
  end if;
  if v_room.owner_id <> v_uid and not public.is_super_admin() then
    raise exception 'Mik düzenini yalnızca oda sahibi değiştirebilir' using errcode = '42501';
  end if;

  if p_layout = 'throne' and not v_room.throne_unlocked then
    perform public.apply_wallet_change(
      v_uid, 'coin', -v_price, 'mall_purchase',
      'throne_layout', p_room_id, v_uid
    );
    v_room.throne_unlocked := true;
  end if;

  v_count := public._seat_count_for_layout(p_layout);
  perform public._resize_room_seats(p_room_id, v_count);

  update public.rooms
    set mic_layout = p_layout,
        mic_seat_count = v_count,
        throne_unlocked = v_room.throne_unlocked,
        updated_at = now()
    where id = p_room_id
    returning * into v_room;

  return v_room;
end;
$$;

revoke all on function public.set_room_mic_layout(uuid, text) from public;
grant execute on function public.set_room_mic_layout(uuid, text) to authenticated;

-- Oda oluştur: display_id = public_id, varsayılan 5+5 mik.
create or replace function public.create_voice_room(
  p_title text,
  p_mic_seat_count int default 10,
  p_announcement text default '',
  p_background_key text default 'night',
  p_password text default null
)
returns public.rooms
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_public_id bigint;
  v_room public.rooms;
begin
  if v_uid is null then
    raise exception 'Giriş gerekli';
  end if;

  select public_id into v_public_id from public.profiles where id = v_uid;
  if v_public_id is null then
    raise exception 'Profil bulunamadı';
  end if;

  update public.rooms
  set is_active = false,
      display_id = null,
      updated_at = now()
  where owner_id = v_uid and is_active = true;

  insert into public.rooms (
    owner_id, title, mic_seat_count, announcement, background_key,
    display_id, mic_layout
  ) values (
    v_uid,
    coalesce(nullif(trim(p_title), ''), 'Oda'),
    10,
    coalesce(p_announcement, ''),
    coalesce(nullif(trim(p_background_key), ''), 'night'),
    v_public_id,
    'ten'
  )
  returning * into v_room;

  if p_password is not null and length(trim(p_password)) > 0 then
    perform public.set_room_lock(v_room.id, trim(p_password));
  end if;

  perform public.join_room(v_room.id, p_password);
  return v_room;
end;
$$;

revoke all on function public.create_voice_room(text, int, text, text, text) from public;
grant execute on function public.create_voice_room(text, int, text, text, text) to authenticated;

drop view if exists public.rooms_public;
create view public.rooms_public
with (security_invoker = true) as
select
  id, owner_id, title, cover_url, announcement, mic_seat_count,
  is_locked, is_active, background_key, music_url, display_id,
  mic_layout, throne_unlocked, created_at, updated_at
from public.rooms;

grant select on public.rooms_public to anon, authenticated, service_role;

-- Mevcut odaları düzene hizala ve koltuk sayısını eşitle.
update public.rooms
set mic_layout = case
  when mic_seat_count = 5 then 'five'
  when mic_seat_count = 10 then 'ten'
  when mic_seat_count = 20 then 'twenty'
  when mic_seat_count = 12 then 'throne'
  else 'ten'
end;

do $resize$
declare
  r record;
  v_count integer;
begin
  for r in select id, mic_layout from public.rooms loop
    v_count := public._seat_count_for_layout(r.mic_layout);
    perform public._resize_room_seats(r.id, v_count);
    update public.rooms
      set mic_seat_count = v_count
      where id = r.id;
  end loop;
end
$resize$;

-- Zengin hediye kataloğu (ekran görüntülerinden).
alter table public.gifts drop constraint if exists gifts_price_positive;
alter table public.gifts
  add constraint gifts_price_positive check (coin_price > 0 and coin_price <= 100000000);

alter table public.gifts
  add column if not exists category text not null default 'gift';

alter table public.gifts drop constraint if exists gifts_category_check;
alter table public.gifts
  add constraint gifts_category_check check (
    category in ('gift', 'relationship', 'event', 'country')
  );

insert into public.gifts (
  code, name_tr, name_en, coin_price, diamond_rate, asset_key, is_fullscreen, sort_order, category
) values
  ('cay', 'Çay', 'Tea', 10, 0.50, 'tea', false, 10, 'gift'),
  ('gul', 'Gül', 'Rose', 20, 0.50, 'rose', false, 20, 'gift'),
  ('kalp', 'Kalp', 'Heart', 50, 0.50, 'heart', false, 30, 'gift'),
  ('opucuk', 'Öpücük', 'Kiss', 50, 0.50, 'kiss', false, 32, 'gift'),
  ('kahve', 'Kahve', 'Coffee', 300, 0.50, 'coffee', false, 35, 'gift'),
  ('ud', 'Ud', 'Oud', 500, 0.50, 'oud', false, 36, 'gift'),
  ('cakmak', 'Çakmak', 'Lighter', 800, 0.50, 'lighter', false, 37, 'gift'),
  ('parfum', 'Parfüm', 'Perfume', 1000, 0.50, 'perfume', false, 40, 'gift'),
  ('cicek', 'Çiçek', 'Flower', 2000, 0.50, 'flower', false, 42, 'gift'),
  ('sampanya', 'Şampanya', 'Champagne', 7777, 0.55, 'champagne', false, 45, 'gift'),
  ('balon', 'Sıcak Hava Balonu', 'Balloon', 7777, 0.55, 'balloon', true, 48, 'gift'),
  ('lambo', 'Lamborghini', 'Lamborghini', 6666, 0.55, 'lambo', true, 50, 'gift'),
  ('ferrari', 'Ferrari', 'Ferrari', 6999, 0.55, 'ferrari', true, 55, 'gift'),
  ('helikopter', 'Helikopter', 'Helicopter', 6999, 0.55, 'heli', true, 60, 'gift'),
  ('roket', 'Roket', 'Rocket', 8888, 0.55, 'rocket', true, 65, 'gift'),
  ('ucak', 'Uçak', 'Jet', 9999, 0.55, 'jet', true, 70, 'gift'),
  ('dogum_gunu', 'İyi ki Doğdun', 'Birthday', 27777, 0.55, 'cake', true, 72, 'gift'),
  ('apollon', 'Apollon', 'Apollon', 49999, 0.55, 'car', true, 74, 'gift'),
  ('yat', 'Lüks Yat', 'Yacht', 19999, 0.60, 'yacht', true, 75, 'gift'),
  ('cicek_yat', 'Çiçek Yat', 'Flower Yacht', 300000, 0.60, 'yacht', true, 76, 'gift'),
  ('kraliyet_yat', 'Kraliyet Yat', 'Royal Yacht', 5000000, 0.60, 'yacht', true, 77, 'gift'),
  ('ruya_kalesi', 'Rüya Kalesi', 'Dream Castle', 50000, 0.60, 'castle', true, 78, 'gift'),
  ('kale', 'Işıltılı Kale', 'Castle', 200000, 0.60, 'castle', true, 80, 'gift'),
  ('gorkemli_kale', 'Görkemli Kale', 'Grand Castle', 200000, 0.60, 'castle', true, 81, 'gift'),
  ('bugatti', 'Bugatti', 'Bugatti', 99999, 0.55, 'car', true, 82, 'gift'),
  ('hiz_bugatti', 'Hız Bugatti', 'Speed Bugatti', 800000, 0.55, 'car', true, 83, 'gift'),
  ('titaniik', 'Titanik', 'Titanic', 499999, 0.60, 'yacht', true, 84, 'gift'),
  ('para', 'Para', 'Cash', 50, 0.50, 'cash', false, 85, 'gift'),
  ('aslan', 'Aslan', 'Lion', 1000, 0.60, 'lion', true, 86, 'gift'),
  ('tac', 'Taç', 'Crown', 500, 0.60, 'crown', true, 87, 'gift'),
  ('sonsuz_bag', 'Sonsuz Bağ', 'Eternal Bond', 500, 0.50, 'bond', true, 88, 'gift'),
  ('ask_oku', 'Aşk Oku', 'Cupid Arrow', 50000, 0.50, 'cupid', true, 10, 'relationship'),
  ('guls_denizi', 'Gül Denizi', 'Sea of Roses', 50000, 0.50, 'roses', true, 20, 'relationship'),
  ('sonsuz_ask', 'Sonsuz Aşk', 'Eternal Love', 99999, 0.55, 'eternal', true, 30, 'relationship'),
  ('yuzuk', 'Yüzük', 'Ring', 20000, 0.50, 'ring', false, 40, 'relationship'),
  ('evlen', 'Evlen', 'Marry', 49999, 0.55, 'marry', true, 50, 'relationship'),
  ('kugu', 'Kuğu Aşkı', 'Swan Love', 30000, 0.50, 'swan', true, 60, 'relationship'),
  ('cp_kalp', 'Kalp Gönder', 'Send Heart', 88, 0.50, 'cp_heart', false, 70, 'relationship'),
  ('arkadas', 'Arkadaş Ol', 'Be Friends', 200, 0.50, 'friends', false, 72, 'relationship'),
  ('ask_mektubu', 'Aşk Mektubu', 'Love Letter', 350, 0.50, 'letter', false, 74, 'relationship'),
  ('ask', 'Aşk', 'Love', 777, 0.50, 'love', false, 76, 'relationship'),
  ('kelebek_kolye', 'Kelebek Kolye', 'Butterfly Necklace', 20000, 0.50, 'necklace', false, 78, 'relationship'),
  ('dans_et', 'Dans Et', 'Dance', 5000, 0.50, 'dance', false, 80, 'relationship'),
  ('ask_adasi', 'Aşk Adası', 'Love Island', 29999, 0.55, 'island', true, 82, 'relationship'),
  ('romantik_ucak', 'Romantik Uçak', 'Romantic Plane', 30000, 0.55, 'jet', true, 84, 'relationship'),
  ('parti_bilet', 'Parti Bileti', 'Party Ticket', 500, 0.50, 'ticket', false, 10, 'event'),
  ('ayicik', 'Sevimli Ayı', 'Cute Bear', 10000, 0.50, 'bear', false, 20, 'event'),
  ('haftalik_yildiz', 'Haftalık Yıldız', 'Weekly Star', 3777, 0.50, 'star', false, 30, 'event'),
  ('oyuncak_parti', 'Oyuncak Parti', 'Toy Party', 1000000, 0.55, 'toy_party', true, 40, 'event'),
  ('neseli_tavsan', 'Neşeli Tavşan', 'Happy Rabbit', 100000, 0.50, 'rabbit', true, 50, 'event'),
  ('ayasofya', 'Ayasofya', 'Hagia Sophia', 4999, 0.50, 'ayasofya', false, 10, 'country'),
  ('kiz_kulesi', 'Kız Kulesi', 'Maiden Tower', 5000, 0.50, 'maiden', false, 20, 'country'),
  ('bayterek', 'Bayterek', 'Bayterek', 5000, 0.50, 'bayterek', false, 30, 'country'),
  ('samarkand', 'SAMARQAND', 'Samarkand', 2999, 0.50, 'samarkand', false, 40, 'country'),
  ('alev_kulesi', 'Alev Kulesi', 'Flame Towers', 2999, 0.50, 'flame', false, 50, 'country'),
  ('ona_haykal', 'ONA HAYKAL', 'Mother Monument', 3000, 0.50, 'monument', false, 60, 'country')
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
