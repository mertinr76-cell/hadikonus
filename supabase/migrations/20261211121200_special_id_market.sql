-- Özel ID market: yüksek jetonlu katalog + özel metin ID satın alma.

alter table public.economy_settings
  add column if not exists special_id_custom_coin_price bigint not null default 100000000;

comment on column public.economy_settings.special_id_custom_coin_price is
  'Kullanıcının kendi seçtiği özel ID (3-8 karakter) jeton fiyatı. Varsayılan 100M.';

insert into public.products (
  code, kind, name_tr, name_en, coin_price, diamond_price, asset_key, lucky_id, sort_order, is_active
)
values
  ('id_888', 'lucky_id', 'Özel ID 888', 'Lucky ID 888', 1000000, 0, null, '888', 50, true),
  ('id_6666', 'lucky_id', 'Özel ID 6666', 'Lucky ID 6666', 10000000, 0, null, '6666', 51, true),
  ('id_520', 'lucky_id', 'Özel ID 520', 'Lucky ID 520', 5000000, 0, null, '520', 52, true),
  ('id_VIP777', 'lucky_id', 'Özel ID VIP777', 'Lucky ID VIP777', 100000000, 0, null, 'VIP777', 53, true),
  ('id_KING', 'lucky_id', 'Özel ID KING', 'Lucky ID KING', 100000000, 0, null, 'KING', 54, true),
  ('id_777', 'lucky_id', 'Özel Numara 777', 'Lucky ID 777', 300, 0, null, '777', 60, true)
on conflict (code) do update
set
  kind = excluded.kind,
  name_tr = excluded.name_tr,
  name_en = excluded.name_en,
  coin_price = excluded.coin_price,
  diamond_price = excluded.diamond_price,
  lucky_id = excluded.lucky_id,
  sort_order = excluded.sort_order,
  is_active = excluded.is_active;

create or replace function public.purchase_custom_lucky_id(p_lucky_id text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_id text := upper(nullif(trim(p_lucky_id), ''));
  v_price bigint := 100000000;
begin
  if v_user is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if not public.is_active_user(v_user) then
    raise exception 'Hesabınız alışveriş yapamaz' using errcode = '42501';
  end if;
  if v_id is null or v_id !~ '^[A-Z0-9]{3,8}$' then
    raise exception 'Özel ID 3-8 harf/rakam olmalı' using errcode = '23514';
  end if;

  select special_id_custom_coin_price
    into v_price
  from public.economy_settings
  where id = true;

  if v_price is null or v_price <= 0 then
    v_price := 100000000;
  end if;

  if exists (
    select 1 from public.profiles
    where lower(lucky_id) = lower(v_id) and id <> v_user
  ) then
    raise exception 'Bu özel ID başkasında' using errcode = '23514';
  end if;

  if exists (
    select 1 from public.profiles
    where id = v_user and lower(coalesce(lucky_id, '')) = lower(v_id)
  ) then
    raise exception 'Bu özel ID zaten sende' using errcode = '23514';
  end if;

  perform public.apply_wallet_change(
    v_user, 'coin', -v_price, 'mall_purchase', 'profile', v_user, v_user
  );

  update public.profiles
    set lucky_id = v_id
  where id = v_user;

  insert into public.admin_audit_log (actor_id, action, target_type, target_id, metadata)
  values (
    v_user,
    'purchase_custom_lucky_id',
    'profile',
    v_user,
    jsonb_build_object('lucky_id', v_id, 'coin_price', v_price)
  );
end;
$$;

revoke all on function public.purchase_custom_lucky_id(text) from public;
grant execute on function public.purchase_custom_lucky_id(text) to authenticated;

comment on function public.purchase_custom_lucky_id(text) is
  'Marketten özel metin ID alır; fiyat economy_settings.special_id_custom_coin_price (varsayılan 100M jeton).';
