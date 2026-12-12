-- Kendine hediye + oda duyuru/profil güncelleme.

-- Tablo check'i self-gift'i engelliyordu; fonksiyon artık izin veriyor.
alter table public.gift_transactions
  drop constraint if exists gift_tx_not_self;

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

  -- CP hediyesi kendini bağlayamaz
  if v_gift.code = 'sonsuz_bag' and p_receiver_id is distinct from v_sender then
    perform public.form_cp(v_sender, p_receiver_id, v_gift_tx);
  end if;

  return v_gift_tx;
end;
$$;

revoke all on function public.send_gift(uuid, uuid, integer, uuid, uuid) from public;
grant execute on function public.send_gift(uuid, uuid, integer, uuid, uuid) to authenticated;

-- Oda duyurusu + kapak (staff)
create or replace function public.update_room_profile(
  p_room_id uuid,
  p_announcement text default null,
  p_cover_url text default null,
  p_title text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_ann text;
  v_title text;
begin
  if v_uid is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if not public.is_room_staff(p_room_id) and not public.is_super_admin() then
    raise exception 'Oda profilini değiştirmek için yetki gerekir' using errcode = '42501';
  end if;

  if p_announcement is not null then
    v_ann := left(trim(p_announcement), 300);
  end if;
  if p_title is not null then
    v_title := left(trim(p_title), 40);
    if v_title is null or v_title = '' then
      raise exception 'Oda adı boş olamaz' using errcode = '23514';
    end if;
  end if;

  update public.rooms
  set
    announcement = coalesce(v_ann, announcement),
    cover_url = case
      when p_cover_url is null then cover_url
      when trim(p_cover_url) = '' then null
      else trim(p_cover_url)
    end,
    title = coalesce(v_title, title)
  where id = p_room_id and is_active;
end;
$$;

revoke all on function public.update_room_profile(uuid, text, text, text) from public;
grant execute on function public.update_room_profile(uuid, text, text, text) to authenticated;
