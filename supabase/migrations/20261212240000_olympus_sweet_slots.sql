-- Gates of Olympus + Sweet Bonanza tarzı slotlar (altın cüzdan).
-- 6x5 ızgara; kazanma oranı game_odds_settings.house_edge_pct ile ayarlanır.

alter table public.room_game_rounds
  drop constraint if exists room_game_code;

alter table public.room_game_rounds
  add constraint room_game_code
  check (game_code in (
    'dice', 'luck', 'slot777', 'wheel', 'fruit',
    'jackpot', 'sphinx', 'greedy', 'lucky777',
    'olympus', 'sweet'
  ));

insert into public.game_odds_settings (
  game_code, house_edge_pct, instant_crash_rate, growth_per_sec, min_stake, max_stake, notes
) values
  ('olympus', 18, 0, 0, 20, 500000, 'Olympus (Zeus) 6x5 slot'),
  ('sweet', 18, 0, 0, 20, 500000, 'Sweet Bonanza 6x5 şeker slot')
on conflict (game_code) do nothing;

drop function if exists public.play_room_game(uuid, text, bigint, text);

create or replace function public.play_room_game(
  p_room_id uuid,
  p_game_code text,
  p_stake bigint,
  p_target text default null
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
  v_win boolean := false;
  v_symbol text;
  v_mult integer := 0;
  v_winner text;
  v_targets text[];
  v_weights integer[];
  v_total integer := 0;
  v_pick integer;
  v_i integer;
  v_acc integer := 0;
  v_odds public.game_odds_settings%rowtype;
  v_win_rate integer;
  v_grid jsonb;
  v_row integer;
  v_col integer;
  v_syms text[];
  v_cell text;
  v_rows jsonb := '[]'::jsonb;
  v_line jsonb;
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
    'dice', 'luck', 'slot777', 'wheel', 'fruit',
    'jackpot', 'sphinx', 'greedy', 'lucky777',
    'olympus', 'sweet'
  ) then
    raise exception 'Geçersiz oyun' using errcode = '23514';
  end if;
  if p_stake is null or p_stake < 1 or p_stake > 2000000 then
    raise exception 'Bahis 1 ile 2000000 altın arasında olmalı' using errcode = '23514';
  end if;

  select * into v_odds from public.game_odds_settings where game_code = p_game_code;
  if found then
    if not v_odds.enabled then
      raise exception 'Bu oyun kapalı' using errcode = '42501';
    end if;
    if p_stake < v_odds.min_stake or p_stake > v_odds.max_stake then
      raise exception 'Bahis % - % altın olmalı', v_odds.min_stake, v_odds.max_stake
        using errcode = '23514';
    end if;
  end if;

  perform public.apply_wallet_change(
    v_user, 'coin', -p_stake, 'game_stake', 'room_game_round', null, v_user
  );

  if p_game_code = 'fruit' then
    v_targets := array['lemon','apple','orange','pear','kiwi','grapes','strawberry','watermelon'];
    v_weights := array[18,18,18,18,12,8,5,3];
    for v_i in 1..array_length(v_weights, 1) loop
      v_total := v_total + v_weights[v_i];
    end loop;
    v_pick := 1 + floor(random() * v_total)::integer;
    for v_i in 1..array_length(v_targets, 1) loop
      v_acc := v_acc + v_weights[v_i];
      if v_pick <= v_acc then
        v_winner := v_targets[v_i];
        exit;
      end if;
    end loop;
    v_mult := case v_winner
      when 'watermelon' then 40
      when 'strawberry' then 25
      when 'kiwi' then 15
      when 'grapes' then 10
      else 5
    end;
    v_win := (p_target is not null and p_target = v_winner);
    if v_win then
      v_payout := p_stake * v_mult;
    end if;
    v_result := jsonb_build_object(
      'game', 'fruit',
      'winner', v_winner,
      'target', p_target,
      'mult', v_mult,
      'stake', p_stake,
      'payout', v_payout,
      'win', v_win
    );

  elsif p_game_code = 'greedy' then
    v_targets := array['tomato','pepper','carrot','corn','shrimp','bone','fish','chicken'];
    v_weights := array[18,18,18,18,10,8,6,4];
    for v_i in 1..array_length(v_weights, 1) loop
      v_total := v_total + v_weights[v_i];
    end loop;
    v_pick := 1 + floor(random() * v_total)::integer;
    for v_i in 1..array_length(v_targets, 1) loop
      v_acc := v_acc + v_weights[v_i];
      if v_pick <= v_acc then
        v_winner := v_targets[v_i];
        exit;
      end if;
    end loop;
    v_mult := case v_winner
      when 'chicken' then 45
      when 'bone' then 15
      when 'fish' then 20
      when 'shrimp' then 10
      else 5
    end;
    v_win := (p_target is not null and p_target = v_winner);
    if v_win then
      v_payout := p_stake * v_mult;
    end if;
    v_result := jsonb_build_object(
      'game', 'greedy',
      'winner', v_winner,
      'target', p_target,
      'mult', v_mult,
      'stake', p_stake,
      'payout', v_payout,
      'win', v_win
    );

  elsif p_game_code in ('olympus', 'sweet') then
    -- 6 sütun × 5 satır cluster slot; house_edge → win band
    v_win_rate := greatest(5, least(45, 100 - coalesce(v_odds.house_edge_pct, 18)::integer));
    if p_game_code = 'olympus' then
      v_syms := array['⚡','👑','💍','🏺','🟣','🔵','🟢','🔴','🟡','SCATTER'];
    else
      v_syms := array['🍬','🍭','🍉','🍇','🍎','🍌','🔔','💜','❤️','SCATTER'];
    end if;

    v_rows := '[]'::jsonb;
    for v_row in 1..5 loop
      v_line := '[]'::jsonb;
      for v_col in 1..6 loop
        v_cell := v_syms[1 + floor(random() * array_length(v_syms, 1))::integer];
        v_line := v_line || jsonb_build_array(v_cell);
      end loop;
      v_rows := v_rows || jsonb_build_array(v_line);
    end loop;
    v_grid := v_rows;

    v_roll := 1 + floor(random() * 100)::integer;
    v_win := v_roll <= v_win_rate;
    if v_win then
      v_mult := case
        when v_roll <= greatest(1, v_win_rate / 10) then 25
        when v_roll <= greatest(2, v_win_rate / 4) then 10
        when v_roll <= greatest(4, v_win_rate / 2) then 5
        else 2
      end;
      v_payout := p_stake * v_mult;
      v_symbol := case
        when v_mult >= 25 and p_game_code = 'olympus' then 'ZEUS'
        when v_mult >= 25 then 'BOMB'
        when p_game_code = 'olympus' then 'LIGHTNING'
        else 'CANDY'
      end;
    else
      v_symbol := 'MISS';
      v_mult := 0;
    end if;

    v_result := jsonb_build_object(
      'game', p_game_code,
      'symbol', v_symbol,
      'stake', p_stake,
      'payout', v_payout,
      'win', v_win,
      'mult', v_mult,
      'roll', v_roll,
      'grid', v_grid,
      'cols', 6,
      'rows', 5
    );

  elsif p_game_code in ('jackpot', 'sphinx', 'lucky777', 'slot777') then
    v_win_rate := 20;
    if found then
      v_win_rate := greatest(5, least(45, 100 - coalesce(v_odds.house_edge_pct, 20)::integer));
    end if;
    v_roll := 1 + floor(random() * 100)::integer;
    v_win := v_roll <= v_win_rate;
    if v_win then
      v_payout := p_stake * (case
        when v_roll <= greatest(1, v_win_rate / 10) then 20
        when v_roll <= greatest(2, v_win_rate / 4) then 8
        when v_roll <= greatest(4, v_win_rate / 2) then 5
        else 3
      end);
      v_symbol := case
        when v_roll <= 2 then 'JACKPOT'
        when p_game_code = 'lucky777' then '777'
        when p_game_code = 'sphinx' then 'SPHINX'
        else 'WILD'
      end;
    else
      v_symbol := (array['10','J','Q','K','A','SCATTER'])[1 + floor(random()*6)::int];
    end if;
    v_result := jsonb_build_object(
      'game', p_game_code,
      'symbol', v_symbol,
      'stake', p_stake,
      'payout', v_payout,
      'win', v_win,
      'roll', v_roll
    );

  elsif p_game_code = 'dice' then
    v_roll := 1 + floor(random() * 6)::integer;
    if v_roll = 6 then
      v_payout := p_stake * 4;
    elsif v_roll >= 5 then
      v_payout := p_stake * 2;
    end if;
    v_result := jsonb_build_object(
      'game', 'dice', 'roll', v_roll, 'stake', p_stake, 'payout', v_payout
    );

  elsif p_game_code = 'luck' then
    v_roll := 1 + floor(random() * 100)::integer;
    v_win := v_roll <= 20;
    if v_win then
      v_payout := p_stake * (2 + floor(random() * 3)::integer);
    end if;
    v_result := jsonb_build_object(
      'game', 'luck', 'score', v_roll, 'stake', p_stake, 'payout', v_payout, 'win', v_win
    );

  else -- wheel
    v_roll := 1 + floor(random() * 100)::integer;
    v_win := v_roll <= 20;
    if v_win then
      v_payout := p_stake * (3 + floor(random() * 3)::integer);
      v_symbol := 'altın';
    else
      v_symbol := 'boş';
    end if;
    v_result := jsonb_build_object(
      'game', 'wheel', 'symbol', v_symbol, 'stake', p_stake, 'payout', v_payout, 'win', v_win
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
      when p_game_code = 'fruit' then
        'Fruit: ' || coalesce(v_result->>'winner','') || ' → +' || v_payout::text
      when p_game_code = 'greedy' then
        'Greedy: ' || coalesce(v_result->>'winner','') || ' → +' || v_payout::text
      when p_game_code = 'olympus' then
        'Olympus: ' || coalesce(v_result->>'symbol','') || ' x' || coalesce(v_result->>'mult','0') || ' → +' || v_payout::text
      when p_game_code = 'sweet' then
        'Sweet: ' || coalesce(v_result->>'symbol','') || ' x' || coalesce(v_result->>'mult','0') || ' → +' || v_payout::text
      when p_game_code in ('jackpot','sphinx','lucky777','slot777') then
        upper(p_game_code) || ': ' || coalesce(v_result->>'symbol','') || ' → +' || v_payout::text
      when p_game_code = 'dice' then
        'Zar: ' || (v_result->>'roll') || ' → +' || v_payout::text
      else
        'Oyun: +' || v_payout::text
    end
  );

  return v_result || jsonb_build_object('round_id', v_id);
end;
$$;

revoke all on function public.play_room_game(uuid, text, bigint, text) from public;
grant execute on function public.play_room_game(uuid, text, bigint, text) to authenticated;
