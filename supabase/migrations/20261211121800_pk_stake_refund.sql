-- Rakipsiz biten PK'da 20 altın iadesi.

create or replace function public.finish_pk(p_match_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_match public.pk_matches%rowtype;
  v_expired boolean;
begin
  if v_uid is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;

  select * into v_match
  from public.pk_matches
  where id = p_match_id
  for update;

  if not found then
    raise exception 'PK bulunamadı' using errcode = 'P0002';
  end if;
  if v_match.status <> 'live' then
    return;
  end if;

  v_expired := v_match.ends_at <= now();
  if not v_expired
     and not public.is_room_staff(v_match.room_id)
     and not public.is_super_admin()
     and v_match.starter_id is distinct from v_uid then
    raise exception 'PK bitirmek için oda yetkisi gerekir' using errcode = '42501';
  end if;

  update public.pk_matches
    set status = 'finished',
        winner = case
          when red_score > blue_score then 'red'::public.pk_side
          when blue_score > red_score then 'blue'::public.pk_side
          else null
        end
    where id = p_match_id;

  -- Rakip hiç katılmadıysa stake iade.
  if v_match.blue_user_id is null
     and v_match.starter_id is not null
     and v_match.stake_coins > 0 then
    perform public.apply_wallet_change(
      v_match.starter_id,
      'coin',
      v_match.stake_coins,
      'refund',
      'pk_refund',
      v_match.id,
      v_uid
    );
  end if;

  insert into public.room_messages (room_id, sender_id, kind, body)
  values (
    v_match.room_id,
    coalesce(v_match.starter_id, v_uid),
    'system',
    case
      when v_match.blue_user_id is null then
        'PK bitti — rakip yok, altın iade edildi.'
      when v_match.red_score > v_match.blue_score then
        'PK bitti — kırmızı kazandı!'
      when v_match.blue_score > v_match.red_score then
        'PK bitti — mavi kazandı!'
      else
        'PK bitti — berabere.'
    end
  );
end;
$$;

grant execute on function public.finish_pk(uuid) to authenticated;
