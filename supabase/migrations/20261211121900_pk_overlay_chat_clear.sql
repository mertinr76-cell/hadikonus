-- Staff sohbet paneli temizleme + rakipsiz PK bitiş metni.

create or replace function public.clear_room_chat(p_room_id uuid)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_count integer;
begin
  if v_uid is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if not public.is_room_staff(p_room_id) and not public.is_super_admin() then
    raise exception 'Sohbeti temizlemek için oda yetkisi gerekir' using errcode = '42501';
  end if;

  delete from public.room_messages
  where room_id = p_room_id;

  get diagnostics v_count = row_count;

  insert into public.room_messages (room_id, sender_id, kind, body)
  values (p_room_id, v_uid, 'system', 'Sohbet paneli temizlendi.');

  return v_count;
end;
$$;

revoke all on function public.clear_room_chat(uuid) from public;
grant execute on function public.clear_room_chat(uuid) to authenticated;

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
  v_no_contest boolean;
  v_body text;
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

  v_no_contest := v_match.blue_user_id is null;

  update public.pk_matches
    set status = 'finished',
        winner = case
          when v_no_contest then null
          when red_score > blue_score then 'red'::public.pk_side
          when blue_score > red_score then 'blue'::public.pk_side
          else null
        end
    where id = p_match_id;

  if v_no_contest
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

  if v_no_contest then
    v_body := 'PK süresi doldu.';
  elsif v_match.red_score > v_match.blue_score then
    v_body := 'PK bitti — kırmızı kazandı!';
  elsif v_match.blue_score > v_match.red_score then
    v_body := 'PK bitti — mavi kazandı!';
  else
    v_body := 'PK bitti — berabere.';
  end if;

  insert into public.room_messages (room_id, sender_id, kind, body)
  values (
    v_match.room_id,
    coalesce(v_match.starter_id, v_uid),
    'system',
    v_body
  );
end;
$$;

grant execute on function public.finish_pk(uuid) to authenticated;
