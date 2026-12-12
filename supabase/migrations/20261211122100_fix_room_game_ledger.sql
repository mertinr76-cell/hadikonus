-- play_room_game ledger_reason düzeltmesi: game_stake / game_payout.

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
  if p_game_code is null or p_game_code not in ('dice', 'luck') then
    raise exception 'Geçersiz oyun' using errcode = '23514';
  end if;
  if p_stake is null or p_stake < 1 or p_stake > 10000 then
    raise exception 'Bahis 1 ile 10000 jeton arasında olmalı' using errcode = '23514';
  end if;

  perform public.apply_wallet_change(
    v_user, 'coin', -p_stake, 'game_stake', 'room_game_round', null, v_user
  );

  if p_game_code = 'dice' then
    v_roll := 1 + floor(random() * 6)::integer;
    if v_roll = 6 then
      v_payout := p_stake * 4;
    elsif v_roll >= 4 then
      v_payout := p_stake * 2;
    else
      v_payout := 0;
    end if;
    v_result := jsonb_build_object(
      'game', 'dice', 'roll', v_roll, 'stake', p_stake, 'payout', v_payout
    );
  else
    v_roll := 1 + floor(random() * 100)::integer;
    if v_roll >= 95 then
      v_payout := p_stake * 8;
    elsif v_roll >= 80 then
      v_payout := p_stake * 3;
    elsif v_roll >= 55 then
      v_payout := p_stake;
    else
      v_payout := 0;
    end if;
    v_result := jsonb_build_object(
      'game', 'luck', 'score', v_roll, 'stake', p_stake, 'payout', v_payout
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
        'Zar attı: ' || (v_result->>'roll') || ' → +' || v_payout::text
      else
        'Şans oyunu: ' || (v_result->>'score') || ' → +' || v_payout::text
    end
  );

  return v_result || jsonb_build_object('round_id', v_id);
end;
$$;

grant execute on function public.play_room_game(uuid, text, bigint) to authenticated;
