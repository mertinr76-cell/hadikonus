-- Uçak (Aviator) oyunu + admin oran ayarları.
-- Crash formülü: side-quest-dev/aviator-verifier (SHA-512, house edge ayarlanabilir).

create extension if not exists pgcrypto;

create table if not exists public.game_odds_settings (
  game_code text primary key,
  house_edge_pct numeric(6,3) not null default 3
    check (house_edge_pct >= 0 and house_edge_pct <= 50),
  instant_crash_rate numeric(8,6) not null default 0.01
    check (instant_crash_rate >= 0 and instant_crash_rate <= 0.5),
  growth_per_sec numeric(8,4) not null default 0.55
    check (growth_per_sec >= 0 and growth_per_sec <= 5),
  min_stake bigint not null default 10
    check (min_stake >= 1),
  max_stake bigint not null default 1000000
    check (max_stake >= min_stake),
  enabled boolean not null default true,
  notes text not null default '',
  updated_at timestamptz not null default now()
);

insert into public.game_odds_settings (
  game_code, house_edge_pct, instant_crash_rate, growth_per_sec, min_stake, max_stake, notes
) values
  ('plane', 3, 0.01, 0.55, 10, 2000000, 'Uçak (Aviator) — SHA512 crash'),
  ('fruit', 0, 0, 0, 100, 2000000, 'Fruit bahis tahtası'),
  ('greedy', 0, 0, 0, 100, 1000000, 'Greedy Baby'),
  ('jackpot', 20, 0, 0, 10, 500000, 'Jackpot slot (~%20 win band)'),
  ('sphinx', 20, 0, 0, 10, 500000, 'Sphinx slot'),
  ('lucky777', 20, 0, 0, 100, 500000, 'Lucky 777')
on conflict (game_code) do nothing;

alter table public.game_odds_settings enable row level security;

drop policy if exists game_odds_select on public.game_odds_settings;
create policy game_odds_select on public.game_odds_settings
  for select to authenticated
  using (true);

drop policy if exists game_odds_admin_write on public.game_odds_settings;
create policy game_odds_admin_write on public.game_odds_settings
  for all to authenticated
  using (public.is_super_admin())
  with check (public.is_super_admin());

grant select on public.game_odds_settings to authenticated;
grant update, insert on public.game_odds_settings to authenticated;

create table if not exists public.plane_rounds (
  id uuid primary key default gen_random_uuid(),
  room_id uuid not null references public.rooms (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  stake_coins bigint not null check (stake_coins > 0),
  crash_point numeric(12,2) not null,
  cashout_mult numeric(12,2),
  payout_coins bigint not null default 0,
  status text not null default 'live'
    check (status in ('live', 'cashed', 'crashed')),
  server_seed text not null,
  seed_hash text not null,
  started_at timestamptz not null default now(),
  ended_at timestamptz
);

create index if not exists plane_rounds_user_live_idx
  on public.plane_rounds (user_id, status)
  where status = 'live';

alter table public.plane_rounds enable row level security;

drop policy if exists plane_rounds_select on public.plane_rounds;
create policy plane_rounds_select on public.plane_rounds
  for select to authenticated
  using (user_id = auth.uid() or public.is_super_admin());

grant select on public.plane_rounds to authenticated;

-- 13 hex karakter → 52-bit sayı (verifier ile aynı)
create or replace function public._hex13_to_numeric(p_hex text)
returns numeric
language plpgsql
immutable
as $$
declare
  v_hex text := lower(substr(coalesce(p_hex, ''), 1, 13));
  v_i integer;
  v_c integer;
  v_acc numeric := 0;
begin
  if length(v_hex) < 13 then
    v_hex := rpad(v_hex, 13, '0');
  end if;
  for v_i in 1..13 loop
    v_c := ascii(substr(v_hex, v_i, 1));
    if v_c >= 48 and v_c <= 57 then
      v_c := v_c - 48;
    elsif v_c >= 97 and v_c <= 102 then
      v_c := v_c - 87;
    else
      v_c := 0;
    end if;
    v_acc := v_acc * 16 + v_c;
  end loop;
  return v_acc;
end;
$$;

-- Crash noktası: (100-edge)/(1-n)/100 ; n < instant → 1.00
create or replace function public._plane_crash_point(
  p_server_seed text,
  p_house_edge_pct numeric,
  p_instant_rate numeric
)
returns numeric
language plpgsql
immutable
as $$
declare
  v_hash text;
  v_hex text;
  v_decimal numeric;
  v_norm numeric;
  v_edge numeric;
  v_raw numeric;
  v_crash numeric;
begin
  v_hash := encode(digest(p_server_seed, 'sha512'), 'hex');
  v_hex := substr(v_hash, 1, 13);
  v_decimal := public._hex13_to_numeric(v_hex);
  v_norm := v_decimal / power(2::numeric, 52);
  if v_norm < greatest(coalesce(p_instant_rate, 0.01), 0) then
    return 1.00;
  end if;
  -- verifier: 97 = 100 - 3% house edge
  v_edge := greatest(50::numeric, least(100::numeric, 100 - coalesce(p_house_edge_pct, 3)));
  v_raw := (v_edge / (1 - v_norm)) / 100;
  v_crash := trunc(v_raw * 100) / 100;
  if v_crash < 1.00 then
    v_crash := 1.00;
  end if;
  if v_crash > 100000 then
    v_crash := 100000;
  end if;
  return v_crash;
end;
$$;

create or replace function public.start_plane_game(
  p_room_id uuid,
  p_stake bigint
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_odds public.game_odds_settings%rowtype;
  v_seed text;
  v_hash text;
  v_crash numeric;
  v_id uuid := gen_random_uuid();
begin
  if v_user is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if not public.is_active_user(v_user) then
    raise exception 'Hesabınız oyun oynayamaz' using errcode = '42501';
  end if;
  if not public.is_room_member(p_room_id) and not public.is_super_admin() then
    raise exception 'Oyunu oynamak için odada olmalısınız' using errcode = '42501';
  end if;

  select * into v_odds from public.game_odds_settings where game_code = 'plane';
  if not found or not v_odds.enabled then
    raise exception 'Uçak oyunu kapalı' using errcode = '42501';
  end if;
  if p_stake is null or p_stake < v_odds.min_stake or p_stake > v_odds.max_stake then
    raise exception 'Bahis % - % altın olmalı', v_odds.min_stake, v_odds.max_stake
      using errcode = '23514';
  end if;

  if exists (
    select 1 from public.plane_rounds
    where user_id = v_user and status = 'live'
  ) then
    raise exception 'Zaten uçuştasın — önce çekil veya bekle' using errcode = '23514';
  end if;

  perform public.apply_wallet_change(
    v_user, 'coin', -p_stake, 'game_stake', 'plane_round', v_id, v_user
  );

  v_seed := replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');
  v_hash := encode(digest(v_seed, 'sha512'), 'hex');
  v_crash := public._plane_crash_point(
    v_seed, v_odds.house_edge_pct, v_odds.instant_crash_rate
  );

  insert into public.plane_rounds (
    id, room_id, user_id, stake_coins, crash_point, status, server_seed, seed_hash
  ) values (
    v_id, p_room_id, v_user, p_stake, v_crash, 'live', v_seed, v_hash
  );

  -- crash_point istemciye verilmez; sadece hash + büyüme hızı
  return jsonb_build_object(
    'round_id', v_id,
    'stake', p_stake,
    'seed_hash', v_hash,
    'growth_per_sec', v_odds.growth_per_sec,
    'started_at', now()
  );
end;
$$;

-- Canlı tur senkronu: crash zamanı gelince status=crashed (çarpan sızdırmaz)
create or replace function public.sync_plane_game(p_round_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_round public.plane_rounds%rowtype;
  v_odds public.game_odds_settings%rowtype;
  v_elapsed numeric;
  v_mult numeric;
begin
  if v_user is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;

  select * into v_round from public.plane_rounds where id = p_round_id for update;
  if not found or v_round.user_id <> v_user then
    raise exception 'Tur bulunamadı' using errcode = 'P0002';
  end if;

  if v_round.status <> 'live' then
    return jsonb_build_object(
      'status', v_round.status,
      'crash_point', v_round.crash_point,
      'cashout_mult', v_round.cashout_mult,
      'payout', v_round.payout_coins,
      'seed', v_round.server_seed,
      'seed_hash', v_round.seed_hash
    );
  end if;

  select * into v_odds from public.game_odds_settings where game_code = 'plane';
  v_elapsed := greatest(0, extract(epoch from (now() - v_round.started_at)));
  v_mult := 1 + v_elapsed * coalesce(v_odds.growth_per_sec, 0.55);

  if v_mult + 0.02 >= v_round.crash_point then
    update public.plane_rounds
      set status = 'crashed', ended_at = now(), payout_coins = 0
      where id = v_round.id;

    insert into public.room_messages (room_id, sender_id, kind, body)
    values (
      v_round.room_id,
      v_user,
      'system',
      'Uçak düştü x' || to_char(v_round.crash_point, 'FM999999990.00')
    );

    return jsonb_build_object(
      'status', 'crashed',
      'mult', v_round.crash_point,
      'crash_point', v_round.crash_point,
      'payout', 0,
      'seed', v_round.server_seed,
      'seed_hash', v_round.seed_hash
    );
  end if;

  return jsonb_build_object(
    'status', 'live',
    'mult', trunc(v_mult * 100) / 100,
    'seed_hash', v_round.seed_hash
  );
end;
$$;

create or replace function public.cashout_plane_game(
  p_round_id uuid,
  p_cashout_mult numeric
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_round public.plane_rounds%rowtype;
  v_odds public.game_odds_settings%rowtype;
  v_elapsed numeric;
  v_server_mult numeric;
  v_claim numeric;
  v_payout bigint;
begin
  if v_user is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;

  select * into v_round from public.plane_rounds where id = p_round_id for update;
  if not found or v_round.user_id <> v_user then
    raise exception 'Tur bulunamadı' using errcode = 'P0002';
  end if;
  if v_round.status <> 'live' then
    raise exception 'Tur bitmiş' using errcode = '23514';
  end if;

  select * into v_odds from public.game_odds_settings where game_code = 'plane';
  v_elapsed := greatest(0, extract(epoch from (now() - v_round.started_at)));
  v_server_mult := 1 + v_elapsed * coalesce(v_odds.growth_per_sec, 0.55);

  -- Önce crash kontrolü
  if v_server_mult + 0.02 >= v_round.crash_point then
    update public.plane_rounds
      set status = 'crashed', ended_at = now(), payout_coins = 0
      where id = v_round.id;
    return jsonb_build_object(
      'status', 'crashed',
      'crash_point', v_round.crash_point,
      'payout', 0,
      'seed', v_round.server_seed,
      'seed_hash', v_round.seed_hash
    );
  end if;

  v_claim := least(
    greatest(coalesce(p_cashout_mult, 1.01), 1.01),
    trunc(v_server_mult * 100) / 100
  );
  if v_claim > v_round.crash_point then
    update public.plane_rounds
      set status = 'crashed', ended_at = now(), payout_coins = 0
      where id = v_round.id;
    return jsonb_build_object(
      'status', 'crashed',
      'crash_point', v_round.crash_point,
      'payout', 0,
      'seed', v_round.server_seed
    );
  end if;

  v_payout := floor(v_round.stake_coins * v_claim)::bigint;
  if v_payout < 1 then
    raise exception 'Çekim tutarı geçersiz' using errcode = '23514';
  end if;

  update public.plane_rounds
    set status = 'cashed',
        cashout_mult = v_claim,
        payout_coins = v_payout,
        ended_at = now()
    where id = v_round.id;

  perform public.apply_wallet_change(
    v_user, 'coin', v_payout, 'game_payout', 'plane_round', v_round.id, v_user
  );

  insert into public.room_messages (room_id, sender_id, kind, body)
  values (
    v_round.room_id,
    v_user,
    'system',
    'Uçak: x' || to_char(v_claim, 'FM999999990.00') || ' çekildi → +' || v_payout::text
  );

  return jsonb_build_object(
    'status', 'cashed',
    'cashout_mult', v_claim,
    'crash_point', v_round.crash_point,
    'payout', v_payout,
    'seed', v_round.server_seed,
    'seed_hash', v_round.seed_hash
  );
end;
$$;

create or replace function public.get_plane_odds()
returns public.game_odds_settings
language sql
stable
security definer
set search_path = public
as $$
  select * from public.game_odds_settings where game_code = 'plane';
$$;

revoke all on function public.start_plane_game(uuid, bigint) from public;
revoke all on function public.sync_plane_game(uuid) from public;
revoke all on function public.cashout_plane_game(uuid, numeric) from public;
revoke all on function public.get_plane_odds() from public;
grant execute on function public.start_plane_game(uuid, bigint) to authenticated;
grant execute on function public.sync_plane_game(uuid) to authenticated;
grant execute on function public.cashout_plane_game(uuid, numeric) to authenticated;
grant execute on function public.get_plane_odds() to authenticated;
