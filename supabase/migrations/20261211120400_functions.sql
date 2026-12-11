-- Para ve yetki değişen her iş burada, tek transaction içinde yapılır.
-- Üye bu fonksiyonları çağırır; cüzdan tablosuna doğrudan yazamaz.
-- Hata metinleri uygulama ekranında gösterilebilsin diye Türkçedir.

create or replace function public.istanbul_today()
returns date
language sql
stable
set search_path = public
as $$
  select (now() at time zone 'Europe/Istanbul')::date;
$$;

create or replace function public.hash_secret(p_secret text)
returns text
language sql
volatile
set search_path = public, extensions
as $$
  select crypt(p_secret, gen_salt('bf', 8));
$$;

create or replace function public.is_room_member(p_room uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.room_members member
    where member.room_id = p_room
      and member.user_id = auth.uid()
      and member.left_at is null
  );
$$;

create or replace function public.is_room_staff(p_room uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select public.is_super_admin() or exists (
    select 1
    from public.room_members member
    where member.room_id = p_room
      and member.user_id = auth.uid()
      and member.left_at is null
      and member.role in ('owner', 'room_admin')
  );
$$;

create or replace function public.is_room_owner(p_room uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select public.is_super_admin() or exists (
    select 1
    from public.room_members member
    where member.room_id = p_room
      and member.user_id = auth.uid()
      and member.left_at is null
      and member.role = 'owner'
  );
$$;

create or replace function public.room_is_visible(p_room uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.rooms room
    where room.id = p_room
      and (
        room.is_active
        or room.owner_id = auth.uid()
        or public.is_super_admin()
        or public.is_room_member(room.id)
      )
  );
$$;

create or replace function public.has_visitor_perk(p_user uuid default auth.uid())
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.user_nobles noble
    join public.noble_tiers tier on tier.id = noble.tier_id
    where noble.user_id = p_user
      and noble.expires_at > now()
      and tier.see_visitors
  );
$$;

create or replace function public.is_device_banned(p_device_id text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.bans ban
    where ban.scope = 'device'
      and ban.device_id = p_device_id
      and ban.revoked_at is null
      and (ban.expires_at is null or ban.expires_at > now())
  );
$$;

create or replace function public.write_audit(
  p_actor uuid,
  p_action text,
  p_target_type text,
  p_target_id uuid,
  p_metadata jsonb default '{}'::jsonb
)
returns void
language sql
security definer
set search_path = public
as $$
  insert into public.admin_audit_log (actor_id, action, target_type, target_id, metadata)
  values (p_actor, p_action, p_target_type, p_target_id, coalesce(p_metadata, '{}'::jsonb));
$$;

create or replace function public.apply_wallet_change(
  p_user_id uuid,
  p_currency public.wallet_currency,
  p_amount bigint,
  p_reason public.ledger_reason,
  p_reference_type text,
  p_reference_id uuid,
  p_actor uuid
)
returns bigint
language plpgsql
security definer
set search_path = public
as $$
declare
  v_balance bigint;
begin
  if p_amount = 0 then
    raise exception 'Tutar sıfır olamaz' using errcode = '23514';
  end if;

  if p_currency = 'coin' then
    select coin_balance
      into v_balance
      from public.wallets
      where user_id = p_user_id
      for update;
  else
    select diamond_balance
      into v_balance
      from public.wallets
      where user_id = p_user_id
      for update;
  end if;

  if v_balance is null then
    raise exception 'Cüzdan bulunamadı' using errcode = 'P0002';
  end if;

  if v_balance + p_amount < 0 then
    raise exception 'Yetersiz bakiye' using errcode = '23514';
  end if;

  v_balance := v_balance + p_amount;

  if p_currency = 'coin' then
    update public.wallets
      set coin_balance = v_balance
      where user_id = p_user_id;
  else
    update public.wallets
      set diamond_balance = v_balance
      where user_id = p_user_id;
  end if;

  insert into public.wallet_transactions (
    user_id, currency, amount, balance_after, reason,
    reference_type, reference_id, created_by
  ) values (
    p_user_id, p_currency, p_amount, v_balance, p_reason,
    p_reference_type, p_reference_id, p_actor
  );

  return v_balance;
end;
$$;

create or replace function public.lock_wallet_pair(p_first uuid, p_second uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_low uuid;
  v_high uuid;
begin
  if p_first = p_second then
    perform 1 from public.wallets where user_id = p_first for update;
    return;
  end if;

  if p_first < p_second then
    v_low := p_first;
    v_high := p_second;
  else
    v_low := p_second;
    v_high := p_first;
  end if;

  perform 1 from public.wallets where user_id = v_low for update;
  perform 1 from public.wallets where user_id = v_high for update;
end;
$$;

create or replace function public.form_cp(
  p_sender uuid,
  p_receiver uuid,
  p_gift_tx uuid
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_low uuid;
  v_high uuid;
begin
  if p_sender < p_receiver then
    v_low := p_sender;
    v_high := p_receiver;
  else
    v_low := p_receiver;
    v_high := p_sender;
  end if;

  if exists (
    select 1
    from public.cp_bonds bond
    where bond.status = 'active'
      and (bond.user_low in (p_sender, p_receiver) or bond.user_high in (p_sender, p_receiver))
      and not (bond.user_low = v_low and bond.user_high = v_high)
  ) then
    raise exception 'Bu kişilerden birinin zaten bir CP bağı var'
      using errcode = '23514';
  end if;

  insert into public.cp_bonds (user_low, user_high, status, gift_transaction_id, formed_at, ended_at)
  values (v_low, v_high, 'active', p_gift_tx, now(), null)
  on conflict (user_low, user_high) do update
    set status = 'active',
        gift_transaction_id = excluded.gift_transaction_id,
        formed_at = now(),
        ended_at = null;
end;
$$;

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

  select * into v_gift
  from public.gifts
  where id = p_gift_id and is_active;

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
  end if;

  if v_gift.code = 'sonsuz_bag' then
    perform public.form_cp(v_sender, p_receiver_id, v_gift_tx);
  end if;

  return v_gift_tx;
end;
$$;

create or replace function public.purchase_product(
  p_product_id uuid,
  p_pay_with public.wallet_currency
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_product public.products%rowtype;
  v_price integer;
  v_source public.inventory_source;
  v_inventory uuid;
begin
  if v_user is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if not public.is_active_user(v_user) then
    raise exception 'Hesabınız alışveriş yapamaz' using errcode = '42501';
  end if;

  select * into v_product
  from public.products
  where id = p_product_id and is_active
  for update;

  if not found then
    raise exception 'Ürün bulunamadı' using errcode = 'P0002';
  end if;

  if exists (
    select 1 from public.user_inventory
    where user_id = v_user and product_id = p_product_id
  ) then
    raise exception 'Bu ürün sende zaten var' using errcode = '23514';
  end if;

  if v_product.kind = 'lucky_id' and exists (
    select 1 from public.profiles
    where lower(lucky_id) = lower(v_product.lucky_id)
      and id <> v_user
  ) then
    raise exception 'Bu özel numara başkasında' using errcode = '23514';
  end if;

  if v_product.coin_price = 0 and v_product.diamond_price = 0 then
    v_source := 'free';
  elsif p_pay_with = 'coin' then
    if v_product.coin_price <= 0 then
      raise exception 'Bu ürün jetonla alınamaz' using errcode = '23514';
    end if;
    v_price := v_product.coin_price;
    v_source := 'purchase';
    perform public.apply_wallet_change(
      v_user, 'coin', -v_price::bigint, 'mall_purchase', 'product', p_product_id, v_user
    );
  else
    if v_product.diamond_price <= 0 then
      raise exception 'Bu ürün elmasla alınamaz' using errcode = '23514';
    end if;
    v_price := v_product.diamond_price;
    v_source := 'purchase';
    perform public.apply_wallet_change(
      v_user, 'diamond', -v_price::bigint, 'mall_purchase', 'product', p_product_id, v_user
    );
  end if;

  insert into public.user_inventory (user_id, product_id, source)
  values (v_user, p_product_id, v_source)
  returning id into v_inventory;

  if v_product.kind = 'lucky_id' then
    update public.profiles
      set lucky_id = v_product.lucky_id
      where id = v_user;
  end if;

  return v_inventory;
end;
$$;

create or replace function public.equip_cosmetic(p_product_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_product public.products%rowtype;
  v_owned boolean;
begin
  if v_user is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;

  select * into v_product from public.products where id = p_product_id and is_active;
  if not found then
    raise exception 'Ürün bulunamadı' using errcode = 'P0002';
  end if;
  if v_product.kind not in ('bubble', 'frame', 'entrance') then
    raise exception 'Bu ürün kuşanılmaz' using errcode = '23514';
  end if;

  v_owned := exists (
    select 1 from public.user_inventory
    where user_id = v_user and product_id = p_product_id
  );
  if not v_owned
    and not (v_product.coin_price = 0 and v_product.diamond_price = 0)
  then
    raise exception 'Önce mağazadan almalısın' using errcode = '42501';
  end if;

  update public.profiles
    set active_bubble_id = case
          when v_product.kind = 'bubble' then p_product_id
          else active_bubble_id
        end,
        active_frame_id = case
          when v_product.kind = 'frame' then p_product_id
          else active_frame_id
        end,
        active_entrance_id = case
          when v_product.kind = 'entrance' then p_product_id
          else active_entrance_id
        end
    where id = v_user;
end;
$$;

create or replace function public.purchase_noble(p_tier_code text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_tier public.noble_tiers%rowtype;
  v_start timestamptz;
begin
  if v_user is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if not public.is_active_user(v_user) then
    raise exception 'Hesabınız soyluluk alamaz' using errcode = '42501';
  end if;

  select * into v_tier
  from public.noble_tiers
  where code = p_tier_code and is_active;

  if not found then
    raise exception 'Soylu kademesi bulunamadı' using errcode = 'P0002';
  end if;

  perform public.apply_wallet_change(
    v_user, 'coin', -v_tier.coin_price::bigint, 'noble_purchase',
    'noble_tier', v_tier.id, v_user
  );

  select greatest(expires_at, now())
    into v_start
    from public.user_nobles
    where user_id = v_user;

  if v_start is null then
    v_start := now();
  end if;

  insert into public.user_nobles (user_id, tier_id, starts_at, expires_at)
  values (v_user, v_tier.id, now(), v_start + make_interval(days => v_tier.duration_days))
  on conflict (user_id) do update
    set tier_id = excluded.tier_id,
        starts_at = now(),
        expires_at = excluded.expires_at;
end;
$$;

create or replace function public.claim_daily_reward()
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_today date;
  v_yesterday date;
  v_prev integer;
  v_day integer;
  v_coins integer;
begin
  if v_user is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if not public.is_active_user(v_user) then
    raise exception 'Hesabınız ödül alamaz' using errcode = '42501';
  end if;

  v_today := public.istanbul_today();
  v_yesterday := v_today - 1;

  if exists (
    select 1 from public.daily_checkins
    where user_id = v_user and claimed_on = v_today
  ) then
    raise exception 'Bugünün ödülü zaten alındı' using errcode = '23514';
  end if;

  select day_number into v_prev
  from public.daily_checkins
  where user_id = v_user and claimed_on = v_yesterday;

  if v_prev is null then
    v_day := 1;
  else
    v_day := (v_prev % 7) + 1;
  end if;

  select coin_amount into v_coins
  from public.daily_rewards
  where day_number = v_day;

  if v_coins is null then
    raise exception 'Günlük ödül tanımlı değil' using errcode = 'P0002';
  end if;

  insert into public.daily_checkins (user_id, claimed_on, day_number, coin_amount)
  values (v_user, v_today, v_day, v_coins);

  perform public.apply_wallet_change(
    v_user, 'coin', v_coins::bigint, 'daily_reward', 'daily_checkin', null, v_user
  );

  return v_coins;
end;
$$;

create or replace function public.convert_diamonds(p_diamond_amount bigint)
returns bigint
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_rate numeric(8, 4);
  v_coins bigint;
  v_spent bigint;
begin
  if v_user is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if p_diamond_amount is null or p_diamond_amount <= 0 then
    raise exception 'Elmas adedi geçersiz' using errcode = '23514';
  end if;

  select diamond_to_coin_rate into v_rate from public.economy_settings where id;

  v_coins := floor(p_diamond_amount * v_rate)::bigint;
  if v_coins < 1 then
    raise exception 'En az 1 jeton edecek kadar elmas gerekir' using errcode = '23514';
  end if;

  v_spent := ceil(v_coins / v_rate)::bigint;
  if v_spent > p_diamond_amount then
    v_spent := p_diamond_amount;
  end if;

  perform public.apply_wallet_change(
    v_user, 'diamond', -v_spent, 'diamond_convert', 'conversion', null, v_user
  );
  perform public.apply_wallet_change(
    v_user, 'coin', v_coins, 'diamond_convert', 'conversion', null, v_user
  );

  return v_coins;
end;
$$;

create or replace function public.create_lucky_packet(
  p_room_id uuid,
  p_total_coins bigint,
  p_count integer,
  p_minutes integer default 10
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_id uuid;
begin
  if v_user is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if not public.is_active_user(v_user) then
    raise exception 'Hesabınız paket gönderemez' using errcode = '42501';
  end if;
  if not public.is_room_member(p_room_id) and not public.is_super_admin() then
    raise exception 'Paketi göndermek için odada olmalısınız' using errcode = '42501';
  end if;
  if p_count is null or p_count < 1 or p_count > 100 then
    raise exception 'Paylaşım adedi 1 ile 100 arasında olmalı' using errcode = '23514';
  end if;
  if p_total_coins is null or p_total_coins < p_count then
    raise exception 'Her paya en az 1 jeton düşmeli' using errcode = '23514';
  end if;
  if p_minutes is null or p_minutes < 1 or p_minutes > 60 then
    raise exception 'Paket süresi 1 ile 60 dakika arasında olmalı' using errcode = '23514';
  end if;

  perform public.apply_wallet_change(
    v_user, 'coin', -p_total_coins, 'lucky_packet_sent', 'lucky_packet', null, v_user
  );

  insert into public.lucky_packets (
    room_id, sender_id, total_coins, remaining_coins,
    total_count, remaining_count, expires_at
  ) values (
    p_room_id, v_user, p_total_coins, p_total_coins,
    p_count, p_count, now() + make_interval(mins => p_minutes)
  )
  returning id into v_id;

  update public.wallet_transactions
    set reference_id = v_id
    where id = (
      select id from public.wallet_transactions
      where user_id = v_user
        and reason = 'lucky_packet_sent'
        and reference_id is null
      order by created_at desc
      limit 1
    );

  insert into public.room_messages (room_id, sender_id, kind, body)
  values (p_room_id, v_user, 'system', 'Bir şans paketi bıraktı');

  return v_id;
end;
$$;

create or replace function public.claim_lucky_packet(p_packet_id uuid)
returns bigint
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_packet public.lucky_packets%rowtype;
  v_amount bigint;
  v_max bigint;
begin
  if v_user is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;

  select * into v_packet
  from public.lucky_packets
  where id = p_packet_id
  for update;

  if not found then
    raise exception 'Şans paketi bulunamadı' using errcode = 'P0002';
  end if;

  if not public.is_room_member(v_packet.room_id) and not public.is_super_admin() then
    raise exception 'Bu paketi almak için odada olmalısınız' using errcode = '42501';
  end if;

  if v_packet.expires_at <= now() then
    if v_packet.remaining_coins > 0 then
      perform public.apply_wallet_change(
        v_packet.sender_id, 'coin', v_packet.remaining_coins,
        'lucky_packet_refund', 'lucky_packet', v_packet.id, v_packet.sender_id
      );
      update public.lucky_packets
        set remaining_coins = 0, remaining_count = 0
        where id = v_packet.id;
    end if;
    raise exception 'Bu şans paketinin süresi doldu' using errcode = '23514';
  end if;

  if v_packet.remaining_count = 0 or v_packet.remaining_coins = 0 then
    raise exception 'Şans paketi tükenmiş' using errcode = '23514';
  end if;

  if exists (
    select 1 from public.lucky_packet_claims
    where packet_id = p_packet_id and user_id = v_user
  ) then
    raise exception 'Bu paketten zaten aldın' using errcode = '23514';
  end if;

  if v_packet.remaining_count = 1 then
    v_amount := v_packet.remaining_coins;
  else
    v_max := v_packet.remaining_coins - (v_packet.remaining_count - 1);
    v_amount := 1 + floor(random() * v_max)::bigint;
    if v_amount > v_max then
      v_amount := v_max;
    end if;
    if v_amount < 1 then
      v_amount := 1;
    end if;
  end if;

  insert into public.lucky_packet_claims (packet_id, user_id, amount)
  values (p_packet_id, v_user, v_amount);

  update public.lucky_packets
    set remaining_coins = remaining_coins - v_amount,
        remaining_count = remaining_count - 1
    where id = p_packet_id;

  perform public.apply_wallet_change(
    v_user, 'coin', v_amount, 'lucky_packet_claimed', 'lucky_packet', p_packet_id, v_user
  );

  return v_amount;
end;
$$;

create or replace function public.set_room_lock(p_room_id uuid, p_password text)
returns void
language plpgsql
security definer
set search_path = public, extensions
as $$
begin
  if auth.uid() is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if not public.is_room_owner(p_room_id) then
    raise exception 'Şifreyi yalnızca oda sahibi değiştirebilir' using errcode = '42501';
  end if;

  if p_password is null or char_length(trim(p_password)) = 0 then
    update public.rooms
      set is_locked = false, password_hash = null
      where id = p_room_id;
    return;
  end if;

  if char_length(p_password) < 4 or char_length(p_password) > 64 then
    raise exception 'Şifre 4 ile 64 karakter arasında olmalı' using errcode = '23514';
  end if;

  update public.rooms
    set is_locked = true,
        password_hash = public.hash_secret(p_password)
    where id = p_room_id;
end;
$$;

create or replace function public.join_room(p_room_id uuid, p_password text default null)
returns void
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_user uuid := auth.uid();
  v_room public.rooms%rowtype;
begin
  if v_user is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if not public.is_active_user(v_user) then
    raise exception 'Hesabınız odaya giremez' using errcode = '42501';
  end if;

  select * into v_room from public.rooms where id = p_room_id and is_active;
  if not found then
    raise exception 'Oda bulunamadı' using errcode = 'P0002';
  end if;

  if exists (
    select 1 from public.bans
    where scope = 'room'
      and room_id = p_room_id
      and user_id = v_user
      and revoked_at is null
      and (expires_at is null or expires_at > now())
  ) then
    raise exception 'Bu odadan yasaklandınız' using errcode = '42501';
  end if;

  if v_room.is_locked and v_room.owner_id <> v_user and not public.is_super_admin() then
    if p_password is null
      or crypt(p_password, v_room.password_hash) is distinct from v_room.password_hash
    then
      raise exception 'Oda şifresi yanlış' using errcode = '42501';
    end if;
  end if;

  insert into public.room_members (room_id, user_id, role)
  values (p_room_id, v_user, 'member')
  on conflict (room_id, user_id) do update
    set left_at = null,
        joined_at = case
          when public.room_members.left_at is null then public.room_members.joined_at
          else now()
        end;
end;
$$;

create or replace function public.leave_room(p_room_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_role public.room_role;
begin
  if v_user is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;

  select role into v_role
  from public.room_members
  where room_id = p_room_id and user_id = v_user and left_at is null;

  if v_role is null then
    return;
  end if;
  if v_role = 'owner' then
    raise exception 'Oda sahibi odadan ayrılamaz. Odayı kapatabilirsiniz.'
      using errcode = '42501';
  end if;

  update public.mic_seats
    set user_id = null
    where room_id = p_room_id and user_id = v_user;

  update public.room_members
    set left_at = now()
    where room_id = p_room_id and user_id = v_user;
end;
$$;

create or replace function public.take_mic_seat(p_room_id uuid, p_seat_index integer)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_seat public.mic_seats%rowtype;
begin
  if v_user is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if not public.is_room_member(p_room_id) then
    raise exception 'Önce odaya katılın' using errcode = '42501';
  end if;

  select * into v_seat
  from public.mic_seats
  where room_id = p_room_id and seat_index = p_seat_index
  for update;

  if not found then
    raise exception 'Koltuk bulunamadı' using errcode = 'P0002';
  end if;
  if v_seat.is_locked then
    raise exception 'Bu koltuk kilitli' using errcode = '42501';
  end if;
  if v_seat.user_id is not null and v_seat.user_id <> v_user then
    raise exception 'Bu koltuk dolu' using errcode = '23514';
  end if;

  update public.mic_seats
    set user_id = null
    where room_id = p_room_id
      and user_id = v_user
      and seat_index <> p_seat_index;

  update public.mic_seats
    set user_id = v_user
    where room_id = p_room_id and seat_index = p_seat_index;
end;
$$;

create or replace function public.leave_mic_seat(p_room_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  update public.mic_seats
    set user_id = null
    where room_id = p_room_id and user_id = auth.uid();
end;
$$;

create or replace function public.set_seat_state(
  p_room_id uuid,
  p_seat_index integer,
  p_locked boolean,
  p_muted boolean,
  p_clear boolean
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_room_staff(p_room_id) then
    raise exception 'Koltukları yalnızca oda yönetimi değiştirebilir' using errcode = '42501';
  end if;

  update public.mic_seats
    set is_locked = p_locked,
        is_muted = p_muted,
        user_id = case when p_clear or p_locked then null else user_id end
    where room_id = p_room_id and seat_index = p_seat_index;

  if not found then
    raise exception 'Koltuk bulunamadı' using errcode = 'P0002';
  end if;
end;
$$;

create or replace function public.set_room_role(
  p_room_id uuid,
  p_user_id uuid,
  p_role public.room_role
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_actor uuid := auth.uid();
begin
  if v_actor is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if not public.is_room_owner(p_room_id) then
    raise exception 'Oda adminini yalnızca oda sahibi atar' using errcode = '42501';
  end if;
  if p_role = 'owner' then
    raise exception 'Oda sahipliği bu yolla devredilemez' using errcode = '42501';
  end if;

  update public.room_members
    set role = p_role
    where room_id = p_room_id
      and user_id = p_user_id
      and left_at is null
      and role <> 'owner';

  if not found then
    raise exception 'Üye bu odada değil' using errcode = 'P0002';
  end if;

  perform public.write_audit(
    v_actor,
    'set_room_role',
    'room_member',
    p_user_id,
    jsonb_build_object('room_id', p_room_id, 'role', p_role)
  );
end;
$$;

create or replace function public.send_dm(
  p_other uuid,
  p_kind public.message_kind,
  p_body text default '',
  p_media_path text default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_low uuid;
  v_high uuid;
  v_thread uuid;
  v_bubble uuid;
  v_id uuid;
begin
  if v_user is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if p_other is null or p_other = v_user then
    raise exception 'Kendinize mesaj gönderemezsiniz' using errcode = '23514';
  end if;
  if p_kind not in ('text', 'image', 'audio') then
    raise exception 'Bu mesaj türü özel sohbette kullanılamaz' using errcode = '23514';
  end if;
  if not public.is_active_user(v_user) then
    raise exception 'Hesabınız mesaj gönderemez' using errcode = '42501';
  end if;
  if exists (
    select 1 from public.blocks
    where (blocker_id = v_user and blocked_id = p_other)
       or (blocker_id = p_other and blocked_id = v_user)
  ) then
    raise exception 'Bu kişiyle mesajlaşamazsınız' using errcode = '42501';
  end if;

  if v_user < p_other then
    v_low := v_user;
    v_high := p_other;
  else
    v_low := p_other;
    v_high := v_user;
  end if;

  insert into public.dm_threads (user_low, user_high)
  values (v_low, v_high)
  on conflict (user_low, user_high) do update
    set created_at = public.dm_threads.created_at
  returning id into v_thread;

  select active_bubble_id into v_bubble from public.profiles where id = v_user;

  insert into public.dm_messages (thread_id, sender_id, kind, body, media_path, bubble_id)
  values (v_thread, v_user, p_kind, coalesce(p_body, ''), p_media_path, v_bubble)
  returning id into v_id;

  return v_id;
end;
$$;

create or replace function public.send_friend_request(p_other uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
begin
  if v_user is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if p_other is null or p_other = v_user then
    raise exception 'Kendinize istek gönderemezsiniz' using errcode = '23514';
  end if;
  if not public.is_active_user(v_user) then
    raise exception 'Hesabınız istek gönderemez' using errcode = '42501';
  end if;

  update public.friendships
    set status = 'accepted',
        updated_at = now()
    where requester_id = p_other
      and addressee_id = v_user
      and status = 'pending';
  if found then
    return;
  end if;

  if exists (
    select 1 from public.friendships
    where status = 'accepted'
      and (
        (requester_id = v_user and addressee_id = p_other)
        or (requester_id = p_other and addressee_id = v_user)
      )
  ) then
    raise exception 'Zaten arkadaşsınız' using errcode = '23514';
  end if;

  insert into public.friendships (requester_id, addressee_id, status)
  values (v_user, p_other, 'pending')
  on conflict (requester_id, addressee_id) do update
    set status = 'pending',
        updated_at = now()
    where public.friendships.status in ('declined', 'cancelled');
end;
$$;

create or replace function public.respond_friend_request(
  p_requester uuid,
  p_accept boolean
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
begin
  if v_user is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;

  update public.friendships
    set status = case when p_accept then 'accepted'::public.friend_status else 'declined'::public.friend_status end,
        updated_at = now()
    where requester_id = p_requester
      and addressee_id = v_user
      and status = 'pending';

  if not found then
    raise exception 'Bekleyen istek bulunamadı' using errcode = 'P0002';
  end if;
end;
$$;

create or replace function public.create_family(p_name text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_name text := trim(p_name);
  v_id uuid;
begin
  if v_user is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if not public.is_active_user(v_user) then
    raise exception 'Hesabınız aile kuramaz' using errcode = '42501';
  end if;
  if v_name is null or char_length(v_name) < 3 or char_length(v_name) > 24 then
    raise exception 'Aile adı 3 ile 24 karakter arasında olmalı' using errcode = '23514';
  end if;
  if exists (select 1 from public.family_members where user_id = v_user) then
    raise exception 'Zaten bir ailen var' using errcode = '23514';
  end if;

  insert into public.families (name, leader_id)
  values (v_name, v_user)
  returning id into v_id;

  insert into public.family_members (family_id, user_id, role)
  values (v_id, v_user, 'leader');

  return v_id;
end;
$$;

create or replace function public.join_family(p_family_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
begin
  if v_user is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if not public.is_active_user(v_user) then
    raise exception 'Hesabınız aileye katılamaz' using errcode = '42501';
  end if;
  if not exists (select 1 from public.families where id = p_family_id) then
    raise exception 'Aile bulunamadı' using errcode = 'P0002';
  end if;
  if exists (select 1 from public.family_members where user_id = v_user) then
    raise exception 'Zaten bir ailen var' using errcode = '23514';
  end if;

  insert into public.family_members (family_id, user_id, role)
  values (p_family_id, v_user, 'member');
end;
$$;

create or replace function public.start_pk(p_room_id uuid, p_seconds integer)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id uuid;
begin
  if not public.is_room_staff(p_room_id) then
    raise exception 'PK yalnızca oda yönetimi başlatabilir' using errcode = '42501';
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

  insert into public.pk_matches (room_id, mode, status, ends_at)
  values (p_room_id, 'in_room', 'live', now() + make_interval(secs => p_seconds))
  returning id into v_id;

  return v_id;
end;
$$;

create or replace function public.add_pk_score(
  p_match_id uuid,
  p_side public.pk_side,
  p_points integer
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_match public.pk_matches%rowtype;
begin
  if p_points is null or p_points <= 0 then
    raise exception 'Puan sıfırdan büyük olmalı' using errcode = '23514';
  end if;

  select * into v_match
  from public.pk_matches
  where id = p_match_id
  for update;

  if not found then
    raise exception 'PK bulunamadı' using errcode = 'P0002';
  end if;
  if not public.is_room_staff(v_match.room_id) then
    raise exception 'Skoru yalnızca oda yönetimi işler' using errcode = '42501';
  end if;
  if v_match.status <> 'live' or v_match.ends_at <= now() then
    update public.pk_matches
      set status = 'finished',
          winner = case
            when red_score > blue_score then 'red'::public.pk_side
            when blue_score > red_score then 'blue'::public.pk_side
            else null
          end
      where id = p_match_id and status = 'live';
    raise exception 'Bu PK bitmiş' using errcode = '23514';
  end if;

  if p_side = 'red' then
    update public.pk_matches
      set red_score = red_score + p_points
      where id = p_match_id;
  else
    update public.pk_matches
      set blue_score = blue_score + p_points
      where id = p_match_id;
  end if;
end;
$$;

create or replace function public.record_profile_visit(p_profile_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
begin
  if v_user is null or p_profile_id is null or p_profile_id = v_user then
    return;
  end if;

  insert into public.profile_visits (profile_id, visitor_id, visited_at)
  values (p_profile_id, v_user, now())
  on conflict (profile_id, visitor_id) do update
    set visited_at = now();
end;
$$;

create or replace function public.leaderboard_wealth(p_days integer default 1)
returns table (user_id uuid, display_name text, score bigint)
language sql
stable
security definer
set search_path = public
as $$
  select profile.id, profile.display_name, coalesce(sum(gift.coin_amount), 0)::bigint as score
  from public.gift_transactions gift
  join public.profiles profile on profile.id = gift.sender_id
  where p_days in (1, 7)
    and gift.created_at >= now() - make_interval(days => p_days)
  group by profile.id, profile.display_name
  order by score desc, profile.display_name
  limit 50;
$$;

create or replace function public.leaderboard_popularity(p_days integer default 1)
returns table (user_id uuid, display_name text, score bigint)
language sql
stable
security definer
set search_path = public
as $$
  select profile.id, profile.display_name, coalesce(sum(gift.diamond_amount), 0)::bigint as score
  from public.gift_transactions gift
  join public.profiles profile on profile.id = gift.receiver_id
  where p_days in (1, 7)
    and gift.created_at >= now() - make_interval(days => p_days)
  group by profile.id, profile.display_name
  order by score desc, profile.display_name
  limit 50;
$$;

create or replace function public.admin_adjust_wallet(
  p_user_id uuid,
  p_currency public.wallet_currency,
  p_amount bigint,
  p_note text default null
)
returns bigint
language plpgsql
security definer
set search_path = public
as $$
declare
  v_actor uuid := auth.uid();
  v_balance bigint;
begin
  if not public.is_super_admin() then
    raise exception 'Yalnızca süper yönetici' using errcode = '42501';
  end if;

  v_balance := public.apply_wallet_change(
    p_user_id, p_currency, p_amount, 'admin_adjust', 'admin', p_user_id, v_actor
  );

  perform public.write_audit(
    v_actor,
    'adjust_wallet',
    'wallet',
    p_user_id,
    jsonb_build_object('currency', p_currency, 'amount', p_amount, 'note', p_note)
  );

  return v_balance;
end;
$$;

create or replace function public.admin_set_ban(
  p_scope public.ban_scope,
  p_reason text,
  p_user_id uuid default null,
  p_device_id text default null,
  p_room_id uuid default null,
  p_expires_at timestamptz default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_actor uuid := auth.uid();
  v_id uuid;
begin
  if not public.is_super_admin() then
    raise exception 'Yalnızca süper yönetici' using errcode = '42501';
  end if;
  if p_user_id is not null and p_user_id = v_actor then
    raise exception 'Kendinizi yasaklayamazsınız' using errcode = '42501';
  end if;
  if p_reason is null or char_length(trim(p_reason)) < 1 then
    raise exception 'Yasak nedeni gerekli' using errcode = '23514';
  end if;

  insert into public.bans (
    user_id, device_id, scope, room_id, reason, expires_at, created_by
  ) values (
    p_user_id, nullif(trim(p_device_id), ''), p_scope, p_room_id, trim(p_reason), p_expires_at, v_actor
  )
  returning id into v_id;

  if p_scope = 'account' then
    update public.profiles
      set standing = case
            when p_expires_at is null then 'banned'::public.account_standing
            else 'suspended'::public.account_standing
          end,
          banned_until = p_expires_at,
          ban_reason = trim(p_reason)
      where id = p_user_id;
  end if;

  perform public.write_audit(
    v_actor, 'set_ban', 'ban', v_id,
    jsonb_build_object('scope', p_scope, 'user_id', p_user_id, 'device_id', p_device_id)
  );

  return v_id;
end;
$$;

create or replace function public.admin_revoke_ban(p_ban_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_actor uuid := auth.uid();
  v_ban public.bans%rowtype;
begin
  if not public.is_super_admin() then
    raise exception 'Yalnızca süper yönetici' using errcode = '42501';
  end if;

  select * into v_ban from public.bans where id = p_ban_id;
  if not found then
    raise exception 'Yasak bulunamadı' using errcode = 'P0002';
  end if;

  update public.bans
    set revoked_at = now(), revoked_by = v_actor
    where id = p_ban_id and revoked_at is null;

  if v_ban.scope = 'account' and not exists (
    select 1 from public.bans
    where user_id = v_ban.user_id
      and scope = 'account'
      and revoked_at is null
      and id <> p_ban_id
  ) then
    update public.profiles
      set standing = 'clear',
          banned_until = null,
          ban_reason = null
      where id = v_ban.user_id;
  end if;

  perform public.write_audit(v_actor, 'revoke_ban', 'ban', p_ban_id, '{}'::jsonb);
end;
$$;

create or replace function public.admin_grant_product(
  p_user_id uuid,
  p_product_id uuid,
  p_note text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_actor uuid := auth.uid();
  v_product public.products%rowtype;
begin
  if not public.is_super_admin() then
    raise exception 'Yalnızca süper yönetici' using errcode = '42501';
  end if;

  select * into v_product from public.products where id = p_product_id;
  if not found then
    raise exception 'Ürün bulunamadı' using errcode = 'P0002';
  end if;

  insert into public.user_inventory (user_id, product_id, source)
  values (p_user_id, p_product_id, 'admin')
  on conflict (user_id, product_id) do nothing;

  if v_product.kind = 'lucky_id' then
    update public.profiles
      set lucky_id = v_product.lucky_id
      where id = p_user_id;
  end if;

  perform public.write_audit(
    v_actor, 'grant_product', 'product', p_product_id,
    jsonb_build_object('user_id', p_user_id, 'note', p_note)
  );
end;
$$;

create or replace function public.admin_set_lucky_id(
  p_user_id uuid,
  p_lucky_id text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_actor uuid := auth.uid();
  v_id text := nullif(trim(p_lucky_id), '');
begin
  if not public.is_super_admin() then
    raise exception 'Yalnızca süper yönetici' using errcode = '42501';
  end if;
  if v_id is not null and v_id !~ '^[A-Za-z0-9]{3,8}$' then
    raise exception 'Özel numara 3 ile 8 harf veya rakam olmalı' using errcode = '23514';
  end if;
  if v_id is not null and exists (
    select 1 from public.profiles
    where lower(lucky_id) = lower(v_id) and id <> p_user_id
  ) then
    raise exception 'Bu özel numara başkasında' using errcode = '23514';
  end if;

  update public.profiles set lucky_id = v_id where id = p_user_id;
  if not found then
    raise exception 'Üye bulunamadı' using errcode = 'P0002';
  end if;

  perform public.write_audit(
    v_actor, 'set_lucky_id', 'profile', p_user_id,
    jsonb_build_object('lucky_id', v_id)
  );
end;
$$;

create or replace function public.admin_set_noble(
  p_user_id uuid,
  p_tier_code text,
  p_days integer
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_actor uuid := auth.uid();
  v_tier uuid;
begin
  if not public.is_super_admin() then
    raise exception 'Yalnızca süper yönetici' using errcode = '42501';
  end if;
  if p_days is null or p_days < 1 or p_days > 365 then
    raise exception 'Süre 1 ile 365 gün arasında olmalı' using errcode = '23514';
  end if;

  select id into v_tier from public.noble_tiers where code = p_tier_code and is_active;
  if v_tier is null then
    raise exception 'Soylu kademesi bulunamadı' using errcode = 'P0002';
  end if;

  insert into public.user_nobles (user_id, tier_id, starts_at, expires_at)
  values (p_user_id, v_tier, now(), now() + make_interval(days => p_days))
  on conflict (user_id) do update
    set tier_id = excluded.tier_id,
        starts_at = now(),
        expires_at = excluded.expires_at;

  perform public.write_audit(
    v_actor, 'set_noble', 'profile', p_user_id,
    jsonb_build_object('tier', p_tier_code, 'days', p_days)
  );
end;
$$;
