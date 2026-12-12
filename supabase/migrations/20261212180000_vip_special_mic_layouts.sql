-- VIP ve özel mik düzenleri + kral (throne) adını koruyarak genişletme.

alter table public.rooms drop constraint if exists rooms_mic_layout_check;
alter table public.rooms
  add constraint rooms_mic_layout_check check (
    mic_layout in ('five', 'ten', 'fifteen', 'twenty', 'throne', 'vip', 'special')
  );

alter table public.rooms
  add column if not exists vip_unlocked boolean not null default false;

alter table public.rooms
  add column if not exists special_unlocked boolean not null default false;

create or replace function public._seat_count_for_layout(p_layout text)
returns integer
language sql
immutable
as $$
  select case p_layout
    when 'five' then 5
    when 'ten' then 10
    when 'fifteen' then 15
    when 'twenty' then 20
    when 'throne' then 12
    when 'vip' then 8
    when 'special' then 10
    else 10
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
  v_throne_price constant bigint := 7000;
  v_vip_price constant bigint := 3000;
  v_special_price constant bigint := 2000;
begin
  if v_uid is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if p_layout not in ('five', 'ten', 'fifteen', 'twenty', 'throne', 'vip', 'special') then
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
      v_uid, 'coin', -v_throne_price, 'mall_purchase',
      'throne_layout', p_room_id, v_uid
    );
    v_room.throne_unlocked := true;
  end if;

  if p_layout = 'vip' and not coalesce(v_room.vip_unlocked, false) then
    perform public.apply_wallet_change(
      v_uid, 'coin', -v_vip_price, 'mall_purchase',
      'vip_layout', p_room_id, v_uid
    );
    v_room.vip_unlocked := true;
  end if;

  if p_layout = 'special' and not coalesce(v_room.special_unlocked, false) then
    perform public.apply_wallet_change(
      v_uid, 'coin', -v_special_price, 'mall_purchase',
      'special_layout', p_room_id, v_uid
    );
    v_room.special_unlocked := true;
  end if;

  v_count := public._seat_count_for_layout(p_layout);
  perform public._resize_room_seats(p_room_id, v_count);

  update public.rooms
    set mic_layout = p_layout,
        mic_seat_count = v_count,
        throne_unlocked = v_room.throne_unlocked,
        vip_unlocked = coalesce(v_room.vip_unlocked, false),
        special_unlocked = coalesce(v_room.special_unlocked, false),
        updated_at = now()
    where id = p_room_id
    returning * into v_room;

  return v_room;
end;
$$;

revoke all on function public.set_room_mic_layout(uuid, text) from public;
grant execute on function public.set_room_mic_layout(uuid, text) to authenticated;

drop view if exists public.rooms_public;
create view public.rooms_public
with (security_invoker = true) as
select
  id, owner_id, title, cover_url, announcement, mic_seat_count,
  is_locked, is_active, background_key, music_url, display_id,
  mic_layout, throne_unlocked, vip_unlocked, special_unlocked,
  created_at, updated_at
from public.rooms;

grant select on public.rooms_public to anon, authenticated, service_role;
