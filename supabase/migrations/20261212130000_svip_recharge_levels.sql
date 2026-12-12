-- SVIP: çekim (yükleme) puanına göre seviye. Falla benzeri birikimli eşikler.

alter table public.profiles
  add column if not exists svip_points bigint not null default 0,
  add column if not exists svip_level integer not null default 0;

alter table public.profiles
  drop constraint if exists profiles_svip_level_range;

alter table public.profiles
  add constraint profiles_svip_level_range check (svip_level between 0 and 10);

alter table public.profiles
  drop constraint if exists profiles_svip_points_nonnegative;

alter table public.profiles
  add constraint profiles_svip_points_nonnegative check (svip_points >= 0);

comment on column public.profiles.svip_points is
  'Ömür boyu yükleme (çekim) puanı. Jeton paketleri buraya yazılır.';
comment on column public.profiles.svip_level is
  'SVIP seviyesi 0–10. svip_points eşiğine göre hesaplanır.';

create table if not exists public.svip_tiers (
  level integer primary key check (level between 1 and 10),
  min_points bigint not null check (min_points >= 0),
  name_tr text not null,
  name_en text not null
);

insert into public.svip_tiers (level, min_points, name_tr, name_en) values
  (1, 50000, 'SVIP 1', 'SVIP 1'),
  (2, 250000, 'SVIP 2', 'SVIP 2'),
  (3, 600000, 'SVIP 3', 'SVIP 3'),
  (4, 1200000, 'SVIP 4', 'SVIP 4'),
  (5, 2500000, 'SVIP 5', 'SVIP 5'),
  (6, 5000000, 'SVIP 6', 'SVIP 6'),
  (7, 10000000, 'SVIP 7', 'SVIP 7'),
  (8, 20000000, 'SVIP 8', 'SVIP 8'),
  (9, 40000000, 'SVIP 9', 'SVIP 9'),
  (10, 80000000, 'SVIP 10', 'SVIP 10')
on conflict (level) do update set
  min_points = excluded.min_points,
  name_tr = excluded.name_tr,
  name_en = excluded.name_en;

alter table public.svip_tiers enable row level security;

drop policy if exists svip_tiers_select on public.svip_tiers;
create policy svip_tiers_select on public.svip_tiers
  for select to authenticated using (true);

create or replace function public.svip_level_for_points(p_points bigint)
returns integer
language sql
stable
as $$
  select coalesce(
    (
      select t.level
      from public.svip_tiers t
      where t.min_points <= greatest(p_points, 0)
      order by t.min_points desc
      limit 1
    ),
    0
  );
$$;

create or replace function public.record_svip_recharge(p_points bigint)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_points bigint;
  v_level integer;
begin
  if v_user is null then
    raise exception 'not authenticated';
  end if;
  if p_points is null or p_points <= 0 then
    raise exception 'invalid points';
  end if;

  update public.profiles
  set
    svip_points = svip_points + p_points,
    svip_level = public.svip_level_for_points(svip_points + p_points),
    updated_at = now()
  where id = v_user
  returning svip_points, svip_level into v_points, v_level;

  return jsonb_build_object(
    'svip_points', v_points,
    'svip_level', v_level
  );
end;
$$;

revoke all on function public.record_svip_recharge(bigint) from public;
grant execute on function public.record_svip_recharge(bigint) to authenticated;

comment on function public.record_svip_recharge(bigint) is
  'Yükleme sonrası SVIP puanı ekler ve seviyeyi günceller.';

-- Ödeme entegrasyonu gelene kadar: paket tap → altın + SVIP puanı.
create or replace function public.simulate_gold_recharge(p_coins bigint)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_coins bigint;
  v_points bigint;
  v_level integer;
begin
  if v_user is null then
    raise exception 'not authenticated';
  end if;
  if p_coins is null or p_coins <= 0 or p_coins > 1000000 then
    raise exception 'invalid coins';
  end if;

  insert into public.wallets (user_id, coin_balance, diamond_balance)
  values (v_user, p_coins, 0)
  on conflict (user_id) do update
    set coin_balance = public.wallets.coin_balance + excluded.coin_balance,
        updated_at = now()
  returning coin_balance into v_coins;

  update public.profiles
  set
    svip_points = svip_points + p_coins,
    svip_level = public.svip_level_for_points(svip_points + p_coins),
    updated_at = now()
  where id = v_user
  returning svip_points, svip_level into v_points, v_level;

  return jsonb_build_object(
    'coin_balance', v_coins,
    'svip_points', v_points,
    'svip_level', v_level,
    'added_coins', p_coins
  );
end;
$$;

revoke all on function public.simulate_gold_recharge(bigint) from public;
grant execute on function public.simulate_gold_recharge(bigint) to authenticated;

comment on function public.simulate_gold_recharge(bigint) is
  'Test/demo yükleme: cüzdana altın ekler ve aynı tutarı SVIP puanına yazar.';
