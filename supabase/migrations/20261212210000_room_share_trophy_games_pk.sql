-- Oda paylaşım, kupa, şans oyunları (%20), PK hediye kilidi.

alter table public.room_game_rounds
  drop constraint if exists room_game_code;

alter table public.room_game_rounds
  add constraint room_game_code
  check (game_code in ('dice', 'luck', 'slot777', 'wheel', 'fruit'));

alter table public.rooms
  add column if not exists invite_code text;

create unique index if not exists rooms_invite_code_uidx
  on public.rooms (invite_code)
  where invite_code is not null;

update public.rooms
set invite_code = upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8))
where invite_code is null;

alter table public.pk_matches
  add column if not exists score_gift_id uuid references public.gifts (id);

alter table public.pk_matches
  add column if not exists opponent_room_id uuid references public.rooms (id);

-- Davet kodu garantile
create or replace function public.ensure_room_invite_code(p_room_id uuid)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_code text;
begin
  select invite_code into v_code from public.rooms where id = p_room_id;
  if v_code is null then
    v_code := upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8));
    update public.rooms set invite_code = v_code where id = p_room_id;
  end if;
  return v_code;
end;
$$;

-- Arkadaşa oda daveti DM
create or replace function public.send_room_invite_dm(
  p_room_id uuid,
  p_other_user_id uuid
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_title text;
  v_code text;
  v_body text;
begin
  if v_uid is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if not public.is_room_member(p_room_id) and not public.is_super_admin() then
    raise exception 'Davet için odada olmalısınız' using errcode = '42501';
  end if;
  if p_other_user_id = v_uid then
    raise exception 'Kendine davet gönderilemez' using errcode = '23514';
  end if;

  select title into v_title from public.rooms where id = p_room_id and is_active;
  if v_title is null then
    raise exception 'Oda bulunamadı' using errcode = 'P0002';
  end if;
  v_code := public.ensure_room_invite_code(p_room_id);
  v_body := 'ROOM_INVITE|' || p_room_id::text || '|' || v_title || '|' || v_code;

  return public.send_dm(
    p_other_user_id,
    'text'::public.message_kind,
    v_body,
    null
  );
end;
$$;

-- Oda kupa sıralaması (hediye gönderenler)
create or replace function public.room_trophy_board(
  p_room_id uuid,
  p_days integer default 1
)
returns table (
  user_id uuid,
  display_name text,
  score bigint
)
language sql
stable
security definer
set search_path = public
as $$
  select
    gt.sender_id as user_id,
    coalesce(p.display_name, 'Üye') as display_name,
    sum(gt.coin_amount)::bigint as score
  from public.gift_transactions gt
  join public.profiles p on p.id = gt.sender_id
  where gt.room_id = p_room_id
    and gt.created_at >= now() - make_interval(days => greatest(1, least(coalesce(p_days, 1), 31)))
  group by gt.sender_id, p.display_name
  order by score desc
  limit 50;
$$;

-- Şans oyunları: slot777 / wheel / fruit — ~%20 kazanma
create or replace function public.play_room_game(
  p_room_id uuid,
  p_game_code text,
  p_stake bigint
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_roll integer;
  v_payout bigint := 0;
  v_result jsonb;
  v_id uuid;
  v_win boolean;
  v_symbol text;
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
  if p_game_code is null or p_game_code not in (
    'dice', 'luck', 'slot777', 'wheel', 'fruit'
  ) then
    raise exception 'Geçersiz oyun' using errcode = '23514';
  end if;
  if p_stake is null or p_stake < 1 or p_stake > 10000 then
    raise exception 'Bahis 1 ile 10000 jeton arasında olmalı' using errcode = '23514';
  end if;

  perform public.apply_wallet_change(
    v_user, 'coin', -p_stake, 'game_stake', 'room_game_round', null, v_user
  );

  v_roll := 1 + floor(random() * 100)::integer;
  v_win := v_roll <= 20; -- %20 kazanma

  if p_game_code = 'dice' then
    v_roll := 1 + floor(random() * 6)::integer;
    if v_roll = 6 then
      v_payout := p_stake * 4;
    elsif v_roll >= 5 then
      v_payout := p_stake * 2;
    else
      v_payout := 0;
    end if;
    -- dice keep classic feel but nudge toward ~20% meaningful wins (5-6)
    v_result := jsonb_build_object(
      'game', 'dice', 'roll', v_roll, 'stake', p_stake, 'payout', v_payout
    );
  elsif p_game_code = 'luck' then
    if v_win then
      v_payout := p_stake * (2 + floor(random() * 3)::integer); -- 2x-4x
    else
      v_payout := 0;
    end if;
    v_result := jsonb_build_object(
      'game', 'luck', 'score', v_roll, 'stake', p_stake, 'payout', v_payout, 'win', v_win
    );
  elsif p_game_code = 'slot777' then
    if v_win then
      v_payout := p_stake * 5;
      v_symbol := '777';
    else
      v_payout := 0;
      v_symbol := (array['XOX','A7B','99X','7X7','ABC'])[1 + floor(random()*5)::int];
    end if;
    v_result := jsonb_build_object(
      'game', 'slot777', 'symbol', v_symbol, 'stake', p_stake, 'payout', v_payout, 'win', v_win
    );
  elsif p_game_code = 'wheel' then
    if v_win then
      v_payout := p_stake * (3 + floor(random() * 3)::integer);
      v_symbol := 'altın';
    else
      v_payout := 0;
      v_symbol := 'boş';
    end if;
    v_result := jsonb_build_object(
      'game', 'wheel', 'symbol', v_symbol, 'stake', p_stake, 'payout', v_payout, 'win', v_win
    );
  else -- fruit
    if v_win then
      v_payout := p_stake * 4;
      v_symbol := (array['🍒🍒🍒','🍋🍋🍋','🍉🍉🍉'])[1 + floor(random()*3)::int];
    else
      v_payout := 0;
      v_symbol := (array['🍒🍋🍉','🍉🍒🍋','🍋🍉🍒'])[1 + floor(random()*3)::int];
    end if;
    v_result := jsonb_build_object(
      'game', 'fruit', 'symbol', v_symbol, 'stake', p_stake, 'payout', v_payout, 'win', v_win
    );
  end if;

  insert into public.room_game_rounds (
    room_id, user_id, game_code, stake_coins, payout_coins, result
  ) values (
    p_room_id, v_user, p_game_code, p_stake, v_payout, v_result
  )
  returning id into v_id;

  update public.wallet_transactions
    set reference_id = v_id
    where id = (
      select id from public.wallet_transactions
      where user_id = v_user
        and reason = 'game_stake'
        and reference_id is null
      order by created_at desc
      limit 1
    );

  if v_payout > 0 then
    perform public.apply_wallet_change(
      v_user, 'coin', v_payout, 'game_payout', 'room_game_round', v_id, v_user
    );
  end if;

  insert into public.room_messages (room_id, sender_id, kind, body)
  values (
    p_room_id,
    v_user,
    'system',
    case
      when p_game_code = 'dice' then
        'Zar: ' || (v_result->>'roll') || ' → +' || v_payout::text
      when p_game_code = 'slot777' then
        'Slot 777: ' || coalesce(v_result->>'symbol','') || ' → +' || v_payout::text
      when p_game_code = 'wheel' then
        'Çark: ' || coalesce(v_result->>'symbol','') || ' → +' || v_payout::text
      when p_game_code = 'fruit' then
        'Meyve: ' || coalesce(v_result->>'symbol','') || ' → +' || v_payout::text
      else
        'Şans: +' || v_payout::text
    end
  );

  return v_result || jsonb_build_object('round_id', v_id);
end;
$$;

grant execute on function public.play_room_game(uuid, text, bigint) to authenticated;

-- PK: hediye seçerek başlat (odalar arası), yalnız o hediye skorlar
drop function if exists public.start_pk(uuid, integer, uuid);

create or replace function public.start_pk(
  p_room_id uuid,
  p_seconds integer,
  p_opponent_id uuid default null,
  p_gift_id uuid default null,
  p_opponent_room_id uuid default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_id uuid;
  v_stake constant bigint := 20;
  v_mode public.pk_mode;
begin
  if v_uid is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if not public.is_room_member(p_room_id) and not public.is_super_admin() then
    raise exception 'PK başlatmak için odada olmalısınız' using errcode = '42501';
  end if;
  if p_seconds is null or p_seconds < 60 or p_seconds > 3600 then
    raise exception 'PK süresi 1 dakika ile 1 saat arasında olmalı' using errcode = '23514';
  end if;
  if p_gift_id is null or not exists (select 1 from public.gifts where id = p_gift_id and is_active) then
    raise exception 'PK için bir hediye seçmelisin' using errcode = '23514';
  end if;
  if exists (
    select 1 from public.pk_matches
    where room_id = p_room_id and status = 'live'
  ) then
    raise exception 'Bu odada zaten süren bir PK var' using errcode = '23514';
  end if;

  v_mode := case
    when p_opponent_room_id is not null then 'cross_room'::public.pk_mode
    else 'in_room'::public.pk_mode
  end;

  if p_opponent_room_id is not null then
    if p_opponent_room_id = p_room_id then
      raise exception 'Aynı oda ile PK olmaz' using errcode = '23514';
    end if;
    if not exists (select 1 from public.rooms where id = p_opponent_room_id and is_active) then
      raise exception 'Rakip oda bulunamadı' using errcode = 'P0002';
    end if;
  end if;

  if p_opponent_id is not null then
    if p_opponent_id = v_uid then
      raise exception 'Kendinizle PK yapamazsınız' using errcode = '23514';
    end if;
  end if;

  perform public.apply_wallet_change(
    v_uid, 'coin', -v_stake, 'mall_purchase', 'pk_start', p_room_id, v_uid
  );

  insert into public.pk_matches (
    room_id, mode, status, ends_at, starter_id, red_user_id, blue_user_id,
    stake_coins, score_gift_id, opponent_room_id
  ) values (
    p_room_id,
    v_mode,
    'live',
    now() + make_interval(secs => p_seconds),
    v_uid,
    v_uid,
    p_opponent_id,
    v_stake,
    p_gift_id,
    p_opponent_room_id
  )
  returning id into v_id;

  insert into public.room_messages (room_id, sender_id, kind, body)
  values (
    p_room_id,
    v_uid,
    'system',
    'PK başladı — yalnızca seçilen hediye bara işler. Odalar arası mücadele!'
  );

  return v_id;
end;
$$;

revoke all on function public.start_pk(uuid, integer, uuid, uuid, uuid) from public;
grant execute on function public.start_pk(uuid, integer, uuid, uuid, uuid) to authenticated;

-- send_gift: PK skoru yalnız score_gift_id eşleşirse
create or replace function public.send_gift(
  p_gift_id uuid,
  p_receiver_id uuid,
  p_quantity integer default 1,
  p_room_id uuid default null,
  p_moment_id uuid default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_sender uuid := auth.uid();
  v_gift public.gifts%rowtype;
  v_coin_amount bigint;
  v_diamond_amount bigint;
  v_sender_coins bigint;
  v_receiver_diamonds bigint;
  v_gift_tx uuid;
  v_pk public.pk_matches%rowtype;
begin
  if v_sender is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if p_receiver_id is null then
    raise exception 'Alıcı seçilmedi' using errcode = '23514';
  end if;
  if p_quantity is null or p_quantity < 1 or p_quantity > 999 then
    raise exception 'Adet 1 ile 999 arasında olmalı' using errcode = '23514';
  end if;
  if not public.is_active_user(v_sender) or not public.is_active_user(p_receiver_id) then
    raise exception 'Bu hesap hediye gönderemez veya alamaz' using errcode = '42501';
  end if;

  select * into v_gift from public.gifts where id = p_gift_id and is_active;
  if not found then
    raise exception 'Hediye bulunamadı' using errcode = 'P0002';
  end if;

  if p_room_id is not null then
    if not exists (select 1 from public.rooms where id = p_room_id and is_active) then
      raise exception 'Oda bulunamadı' using errcode = 'P0002';
    end if;
    if not public.is_room_member(p_room_id) and not public.is_super_admin() then
      raise exception 'Hediyeyi bu odadan göndermek için odada olmalısınız' using errcode = '42501';
    end if;
  end if;

  if p_moment_id is not null and not exists (
    select 1 from public.moments where id = p_moment_id and author_id = p_receiver_id
  ) then
    raise exception 'Gönderi bulunamadı' using errcode = 'P0002';
  end if;

  v_coin_amount := v_gift.coin_price::bigint * p_quantity;
  v_diamond_amount := floor(v_coin_amount * v_gift.diamond_rate)::bigint;

  perform public.lock_wallet_pair(v_sender, p_receiver_id);

  v_sender_coins := public.apply_wallet_change(
    v_sender, 'coin', -v_coin_amount, 'gift_sent', 'gift_transaction', null, v_sender
  );

  insert into public.gift_transactions (
    gift_id, sender_id, receiver_id, room_id, moment_id,
    quantity, coin_amount, diamond_amount
  ) values (
    p_gift_id, v_sender, p_receiver_id, p_room_id, p_moment_id,
    p_quantity, v_coin_amount, v_diamond_amount
  )
  returning id into v_gift_tx;

  update public.wallet_transactions
    set reference_id = v_gift_tx
    where user_id = v_sender
      and reference_type = 'gift_transaction'
      and reference_id is null
      and reason = 'gift_sent'
      and id = (
        select id from public.wallet_transactions
        where user_id = v_sender and reason = 'gift_sent' and reference_id is null
        order by created_at desc
        limit 1
      );

  if v_diamond_amount > 0 then
    v_receiver_diamonds := public.apply_wallet_change(
      p_receiver_id, 'diamond', v_diamond_amount, 'gift_received',
      'gift_transaction', v_gift_tx, v_sender
    );
  end if;

  if p_room_id is not null then
    insert into public.room_messages (room_id, sender_id, kind, body)
    values (
      p_room_id,
      v_sender,
      'gift',
      case
        when p_receiver_id = v_sender then v_gift.name_tr || ' x' || p_quantity::text || ' (kendine)'
        else v_gift.name_tr || ' x' || p_quantity::text
      end
    );

    select * into v_pk
    from public.pk_matches
    where room_id = p_room_id and status = 'live'
    order by started_at desc
    limit 1
    for update;

    if found then
      v_pk := public._finish_pk_if_needed(v_pk.id);
      if v_pk.status = 'live'
         and v_pk.red_user_id is not null
         and v_pk.blue_user_id is not null
         and (v_pk.score_gift_id is null or v_pk.score_gift_id = p_gift_id) then
        if p_receiver_id = v_pk.red_user_id then
          update public.pk_matches
            set red_score = red_score + v_coin_amount
            where id = v_pk.id;
        elsif p_receiver_id = v_pk.blue_user_id then
          update public.pk_matches
            set blue_score = blue_score + v_coin_amount
            where id = v_pk.id;
        end if;
      end if;
    end if;
  end if;

  if v_gift.code = 'sonsuz_bag' and p_receiver_id is distinct from v_sender then
    perform public.form_cp(v_sender, p_receiver_id, v_gift_tx);
  end if;

  return v_gift_tx;
end;
$$;

revoke all on function public.send_gift(uuid, uuid, integer, uuid, uuid) from public;
grant execute on function public.send_gift(uuid, uuid, integer, uuid, uuid) to authenticated;

revoke all on function public.ensure_room_invite_code(uuid) from public;
revoke all on function public.send_room_invite_dm(uuid, uuid) from public;
revoke all on function public.room_trophy_board(uuid, integer) from public;
grant execute on function public.ensure_room_invite_code(uuid) to authenticated;
grant execute on function public.send_room_invite_dm(uuid, uuid) to authenticated;
grant execute on function public.room_trophy_board(uuid, integer) to authenticated;

-- rooms_public invite_code
drop view if exists public.rooms_public;
create view public.rooms_public
with (security_invoker = true) as
select
  id, owner_id, title, cover_url, announcement, mic_seat_count,
  is_locked, is_active, background_key, music_url, display_id,
  mic_layout, throne_unlocked, vip_unlocked, special_unlocked,
  invite_code, created_at, updated_at
from public.rooms;

grant select on public.rooms_public to anon, authenticated, service_role;
