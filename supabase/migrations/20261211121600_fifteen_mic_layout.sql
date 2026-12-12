-- 15 mik düzeni (3x5) — Falla Oda türü seçenekleri: 5 / 10 / 15 / 20.

alter table public.rooms drop constraint if exists rooms_seat_count;
alter table public.rooms
  add constraint rooms_seat_count check (mic_seat_count in (5, 8, 10, 12, 15, 20));

alter table public.rooms drop constraint if exists rooms_mic_layout_check;
alter table public.rooms
  add constraint rooms_mic_layout_check check (
    mic_layout in ('five', 'ten', 'fifteen', 'twenty', 'throne')
  );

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
  v_price constant bigint := 7000;
begin
  if v_uid is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if p_layout not in ('five', 'ten', 'fifteen', 'twenty', 'throne') then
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
