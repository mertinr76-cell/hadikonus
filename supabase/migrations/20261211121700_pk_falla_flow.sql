-- Falla tarzı PK: kırmızı/mavi oyuncular, hediye ile skor, katıl akışı.

alter table public.pk_matches
  add column if not exists starter_id uuid references public.profiles (id);

alter table public.pk_matches
  add column if not exists red_user_id uuid references public.profiles (id);

alter table public.pk_matches
  add column if not exists blue_user_id uuid references public.profiles (id);

alter table public.pk_matches
  add column if not exists stake_coins bigint not null default 0;

comment on column public.pk_matches.red_user_id is 'Kırmızı taraf (başlatan veya atanan).';
comment on column public.pk_matches.blue_user_id is 'Mavi taraf (rakip). Null ise bekliyor.';

create or replace function public._finish_pk_if_needed(p_match_id uuid)
returns public.pk_matches
language plpgsql
security definer
set search_path = public
as $$
declare
  v_match public.pk_matches%rowtype;
begin
  select * into v_match from public.pk_matches where id = p_match_id for update;
  if not found then
    raise exception 'PK bulunamadı' using errcode = 'P0002';
  end if;
  if v_match.status = 'live' and v_match.ends_at <= now() then
    update public.pk_matches
      set status = 'finished',
          winner = case
            when red_score > blue_score then 'red'::public.pk_side
            when blue_score > red_score then 'blue'::public.pk_side
            else null
          end
      where id = p_match_id
      returning * into v_match;
  end if;
  return v_match;
end;
$$;

-- Eski 2 argümanlı imza ile çakışmayı önle; tek imza + default.
drop function if exists public.start_pk(uuid, integer);

-- start_pk: başlatan kırmızı; rakip verilirse mavi de doldurulur.
create or replace function public.start_pk(
  p_room_id uuid,
  p_seconds integer,
  p_opponent_id uuid default null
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
  if exists (
    select 1 from public.pk_matches
    where room_id = p_room_id and status = 'live'
  ) then
    raise exception 'Bu odada zaten süren bir PK var' using errcode = '23514';
  end if;
  if p_opponent_id is not null then
    if p_opponent_id = v_uid then
      raise exception 'Kendinizle PK yapamazsınız' using errcode = '23514';
    end if;
    if not exists (
      select 1 from public.room_members
      where room_id = p_room_id and user_id = p_opponent_id and left_at is null
    ) then
      raise exception 'Rakip odada değil' using errcode = '42501';
    end if;
  end if;

  perform public.apply_wallet_change(
    v_uid, 'coin', -v_stake, 'mall_purchase', 'pk_start', p_room_id, v_uid
  );

  insert into public.pk_matches (
    room_id, mode, status, ends_at, starter_id, red_user_id, blue_user_id, stake_coins
  ) values (
    p_room_id,
    'in_room',
    'live',
    now() + make_interval(secs => p_seconds),
    v_uid,
    v_uid,
    p_opponent_id,
    v_stake
  )
  returning id into v_id;

  insert into public.room_messages (room_id, sender_id, kind, body)
  values (
    p_room_id,
    v_uid,
    'system',
    case
      when p_opponent_id is null then
        'PK başladı — rakip bekleniyor. Kim katılacak?'
      else
        'PK maçı başladı! Hediyeler skor sayılır.'
    end
  );

  return v_id;
end;
$$;

revoke all on function public.start_pk(uuid, integer, uuid) from public;
grant execute on function public.start_pk(uuid, integer, uuid) to authenticated;

create or replace function public.join_pk(p_match_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_match public.pk_matches%rowtype;
begin
  if v_uid is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;

  select * into v_match from public.pk_matches where id = p_match_id for update;
  if not found then
    raise exception 'PK bulunamadı' using errcode = 'P0002';
  end if;
  if v_match.status <> 'live' then
    raise exception 'Bu PK bitmiş' using errcode = '23514';
  end if;
  if v_match.blue_user_id is not null then
    raise exception 'PK zaten dolu' using errcode = '23514';
  end if;
  if v_match.red_user_id = v_uid or v_match.starter_id = v_uid then
    raise exception 'Kendi PK’nıza katılamazsınız' using errcode = '23514';
  end if;
  if not public.is_room_member(v_match.room_id) then
    raise exception 'Önce odaya katılın' using errcode = '42501';
  end if;

  update public.pk_matches
    set blue_user_id = v_uid
    where id = p_match_id;

  insert into public.room_messages (room_id, sender_id, kind, body)
  values (v_match.room_id, v_uid, 'system', 'PK’ya katıldı! Maç devam ediyor.');
end;
$$;

revoke all on function public.join_pk(uuid) from public;
grant execute on function public.join_pk(uuid) to authenticated;

-- Hediye skor: alıcı kırmızı/mavi ise jeton tutarı puana eklenir.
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
  if p_receiver_id is null or p_receiver_id = v_sender then
    raise exception 'Hediyeyi kendinize gönderemezsiniz' using errcode = '23514';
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
      v_gift.name_tr || ' x' || p_quantity::text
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
         and v_pk.blue_user_id is not null then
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

  if v_gift.code = 'sonsuz_bag' then
    perform public.form_cp(v_sender, p_receiver_id, v_gift_tx);
  end if;

  return v_gift_tx;
end;
$$;

-- Süre dolunca herkes bitirebilir; erken bitiş için staff veya başlatan.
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

  insert into public.room_messages (room_id, sender_id, kind, body)
  values (
    v_match.room_id,
    coalesce(v_match.starter_id, v_uid),
    'system',
    case
      when v_match.red_score > v_match.blue_score then 'PK bitti — kırmızı kazandı!'
      when v_match.blue_score > v_match.red_score then 'PK bitti — mavi kazandı!'
      else 'PK bitti — berabere.'
    end
  );
end;
$$;

grant execute on function public.finish_pk(uuid) to authenticated;
