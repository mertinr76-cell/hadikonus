-- Aşama 1 para, yetki ve satır güvenliği kontrolü.
\set ON_ERROR_STOP on

begin;

insert into auth.users (id, email, raw_user_meta_data) values
  (
    '11111111-1111-4111-8111-111111111111',
    'ali@hadikonus.local',
    '{"display_name":"Ali","username":"ali"}'::jsonb
  ),
  (
    '22222222-2222-4222-8222-222222222222',
    'ayse@hadikonus.local',
    '{"display_name":"Ayşe","username":"ayse"}'::jsonb
  ),
  (
    '33333333-3333-4333-8333-333333333333',
    'yonetici@hadikonus.local',
    '{"display_name":"Yönetici","username":"yonetici"}'::jsonb
  );

update public.profiles
  set role = 'super_admin'
  where id = '33333333-3333-4333-8333-333333333333';

update public.wallets
  set coin_balance = 5000
  where user_id = '11111111-1111-4111-8111-111111111111';

do $setup$
begin
  if (select username from public.profiles where id = '11111111-1111-4111-8111-111111111111') <> 'ali' then
    raise exception 'Profil otomatik oluşmadı';
  end if;
  if (select count(*) from public.wallets) <> 3 then
    raise exception 'Cüzdanlar oluşmadı';
  end if;
  if (select count(*) from public.gifts) < 7 then
    raise exception 'Hediye tohumu eksik';
  end if;
end
$setup$;

set local role authenticated;
set local search_path = public;
select set_config('request.jwt.claim.sub', '11111111-1111-4111-8111-111111111111', true);

select public.send_gift(
  (select id from public.gifts where code = 'cay'),
  '22222222-2222-4222-8222-222222222222',
  1,
  null,
  null
);

do $poor$
begin
  begin
    perform public.send_gift(
      (select id from public.gifts where code = 'aslan'),
      '22222222-2222-4222-8222-222222222222',
      999,
      null,
      null
    );
    raise exception 'beklenen hata gelmedi';
  exception
    when others then
      if sqlerrm = 'beklenen hata gelmedi' or sqlerrm not like '%Yetersiz bakiye%' then
        raise;
      end if;
  end;
end
$poor$;

select public.purchase_product(
  (select id from public.products where code = 'bubble_altin'),
  'coin'
);
select public.equip_cosmetic(
  (select id from public.products where code = 'bubble_altin')
);

do $twice$
begin
  begin
    perform public.purchase_product(
      (select id from public.products where code = 'bubble_altin'),
      'coin'
    );
    raise exception 'beklenen hata gelmedi';
  exception
    when others then
      if sqlerrm = 'beklenen hata gelmedi' or sqlerrm not like '%zaten var%' then
        raise;
      end if;
  end;
end
$twice$;

select public.claim_daily_reward();

do $daily_again$
begin
  begin
    perform public.claim_daily_reward();
    raise exception 'beklenen hata gelmedi';
  exception
    when others then
      if sqlerrm = 'beklenen hata gelmedi' or sqlerrm not like '%zaten alındı%' then
        raise;
      end if;
  end;
end
$daily_again$;

reset role;

do $after_shop$
declare
  v_ali bigint;
  v_ayse bigint;
  v_bubble uuid;
  v_product uuid;
  v_wealth bigint;
begin
  select coin_balance into v_ali
  from public.wallets
  where user_id = '11111111-1111-4111-8111-111111111111';
  if v_ali <> 4910 then
    raise exception 'Ali jetonu % beklenen 4910', v_ali;
  end if;

  select diamond_balance into v_ayse
  from public.wallets
  where user_id = '22222222-2222-4222-8222-222222222222';
  if v_ayse <> 5 then
    raise exception 'Ayşe elması % beklenen 5', v_ayse;
  end if;

  select id into v_product from public.products where code = 'bubble_altin';
  select active_bubble_id into v_bubble
  from public.profiles
  where id = '11111111-1111-4111-8111-111111111111';
  if v_bubble is distinct from v_product then
    raise exception 'Baloncuk kuşanılmadı';
  end if;

  select score into v_wealth
  from public.leaderboard_wealth(1)
  where user_id = '11111111-1111-4111-8111-111111111111';
  if v_wealth <> 10 then
    raise exception 'Zenginlik sıralaması % beklenen 10', v_wealth;
  end if;
end
$after_shop$;

set local role authenticated;
set local search_path = public;
select set_config('request.jwt.claim.sub', '11111111-1111-4111-8111-111111111111', true);

insert into public.rooms (id, owner_id, title, mic_seat_count)
values (
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
  '11111111-1111-4111-8111-111111111111',
  'Çay odası',
  8
);

select public.set_room_lock('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '1234');
select public.take_mic_seat('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 0);

select set_config('request.jwt.claim.sub', '22222222-2222-4222-8222-222222222222', true);

do $bad_password$
begin
  begin
    perform public.join_room('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'yanlis');
    raise exception 'beklenen hata gelmedi';
  exception
    when others then
      if sqlerrm = 'beklenen hata gelmedi' or sqlerrm not like '%şifre%' then
        raise;
      end if;
  end;
end
$bad_password$;

select public.join_room('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', '1234');

select set_config('request.jwt.claim.sub', '11111111-1111-4111-8111-111111111111', true);
select public.set_room_role(
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
  '22222222-2222-4222-8222-222222222222',
  'room_admin'
);

select set_config('request.jwt.claim.sub', '22222222-2222-4222-8222-222222222222', true);

do $not_owner$
begin
  begin
    perform public.set_room_role(
      'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
      '11111111-1111-4111-8111-111111111111',
      'member'
    );
    raise exception 'beklenen hata gelmedi';
  exception
    when others then
      if sqlerrm = 'beklenen hata gelmedi' or sqlerrm not like '%oda sahibi%' then
        raise;
      end if;
  end;
end
$not_owner$;

select set_config('request.jwt.claim.sub', '11111111-1111-4111-8111-111111111111', true);

create temp table phase1_ids (
  packet_id uuid,
  pk_id uuid
);

insert into phase1_ids (packet_id)
select public.create_lucky_packet(
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
  100,
  2,
  10
);

select public.claim_lucky_packet((select packet_id from phase1_ids));
select set_config('request.jwt.claim.sub', '22222222-2222-4222-8222-222222222222', true);
select public.claim_lucky_packet((select packet_id from phase1_ids));

select set_config('request.jwt.claim.sub', '11111111-1111-4111-8111-111111111111', true);
update phase1_ids
  set pk_id = public.start_pk('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 120);
select public.add_pk_score((select pk_id from phase1_ids), 'red', 10);
select public.create_family('Yildizlar');
select public.send_dm(
  '22222222-2222-4222-8222-222222222222',
  'text',
  'Merhaba',
  null
);
select public.send_friend_request('22222222-2222-4222-8222-222222222222');

reset role;

do $room_checks$
declare
  v_sum bigint;
  v_role public.room_role;
  v_red bigint;
  v_seat uuid;
begin
  select coalesce(sum(amount), 0) into v_sum
  from public.lucky_packet_claims
  where packet_id = (select packet_id from phase1_ids);
  if v_sum <> 100 then
    raise exception 'Şans paketi toplamı % beklenen 100', v_sum;
  end if;

  if (
    select remaining_coins
    from public.lucky_packets
    where id = (select packet_id from phase1_ids)
  ) <> 0 then
    raise exception 'Şans paketinde artan jeton kaldı';
  end if;

  select role into v_role
  from public.room_members
  where room_id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'
    and user_id = '22222222-2222-4222-8222-222222222222';
  if v_role <> 'room_admin' then
    raise exception 'Oda admini atanmadı';
  end if;

  select red_score into v_red
  from public.pk_matches
  where id = (select pk_id from phase1_ids);
  if v_red <> 10 then
    raise exception 'PK skoru yazılmadı';
  end if;

  select user_id into v_seat
  from public.mic_seats
  where room_id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa' and seat_index = 0;
  if v_seat <> '11111111-1111-4111-8111-111111111111' then
    raise exception 'Mikrofon koltuğu boş kaldı';
  end if;

  if not exists (select 1 from public.families where name = 'Yildizlar') then
    raise exception 'Aile kurulamadı';
  end if;
  if not exists (
    select 1 from public.dm_messages where body = 'Merhaba'
  ) then
    raise exception 'Özel mesaj yazılmadı';
  end if;
  if not exists (
    select 1 from public.friendships
    where requester_id = '11111111-1111-4111-8111-111111111111'
      and addressee_id = '22222222-2222-4222-8222-222222222222'
      and status = 'pending'
  ) then
    raise exception 'Arkadaşlık isteği yok';
  end if;
end
$room_checks$;

update public.wallets
  set diamond_balance = 25
  where user_id = '22222222-2222-4222-8222-222222222222';

set local role authenticated;
set local search_path = public;
select set_config('request.jwt.claim.sub', '22222222-2222-4222-8222-222222222222', true);
select public.convert_diamonds(25);

reset role;

do $convert$
declare
  v_diamonds bigint;
  v_coins bigint;
begin
  select diamond_balance into v_diamonds
  from public.wallets
  where user_id = '22222222-2222-4222-8222-222222222222';
  if v_diamonds <> 5 then
    raise exception 'Artan elmas % beklenen 5', v_diamonds;
  end if;
  if not exists (
    select 1
    from public.wallet_transactions
    where user_id = '22222222-2222-4222-8222-222222222222'
      and reason = 'diamond_convert'
      and currency = 'coin'
      and amount = 2
  ) then
    raise exception 'Elmas jeton günlüğüne yazılmadı';
  end if;
end
$convert$;

set local role authenticated;
set local search_path = public;
select set_config('request.jwt.claim.sub', '22222222-2222-4222-8222-222222222222', true);

do $rls$
declare
  v_count integer;
begin
  select count(*) into v_count from public.wallets;
  if v_count <> 1 then
    raise exception 'Cüzdan gizliliği bozuk, görünen sayı %', v_count;
  end if;
end
$rls$;

reset role;

update public.wallets
  set coin_balance = coin_balance + 500
  where user_id = '11111111-1111-4111-8111-111111111111';

set local role authenticated;
set local search_path = public;
select set_config('request.jwt.claim.sub', '11111111-1111-4111-8111-111111111111', true);

select public.send_gift(
  (select id from public.gifts where code = 'sonsuz_bag'),
  '22222222-2222-4222-8222-222222222222',
  1,
  null,
  null
);

reset role;

do $cp$
begin
  if (
    select count(*)
    from public.cp_bonds
    where status = 'active'
      and user_low = '11111111-1111-4111-8111-111111111111'
      and user_high = '22222222-2222-4222-8222-222222222222'
  ) <> 1 then
    raise exception 'CP bağı kurulmadı';
  end if;
end
$cp$;

set local role authenticated;
set local search_path = public;
select set_config('request.jwt.claim.sub', '33333333-3333-4333-8333-333333333333', true);

select public.admin_adjust_wallet(
  '22222222-2222-4222-8222-222222222222',
  'coin',
  15,
  'deneme'
);
select public.admin_set_ban(
  'device',
  'Test cihazı',
  null,
  'cihaz-test-001',
  null,
  null
);
select public.admin_set_noble(
  '22222222-2222-4222-8222-222222222222',
  'kont',
  30
);

reset role;

do $admin$
begin
  if not exists (
    select 1
    from public.wallet_transactions
    where user_id = '22222222-2222-4222-8222-222222222222'
      and reason = 'admin_adjust'
      and currency = 'coin'
      and amount = 15
  ) then
    raise exception 'Yönetici jeton ekleyemedi';
  end if;
  if not public.is_device_banned('cihaz-test-001') then
    raise exception 'Cihaz yasağı görünmüyor';
  end if;
  if not exists (
    select 1
    from public.user_nobles noble
    join public.noble_tiers tier on tier.id = noble.tier_id
    where noble.user_id = '22222222-2222-4222-8222-222222222222'
      and tier.code = 'kont'
      and noble.expires_at > now()
  ) then
    raise exception 'Soylu kartı yazılmadı';
  end if;
  if (select count(*) from public.admin_audit_log) < 3 then
    raise exception 'Yönetici günlüğü eksik';
  end if;
end
$admin$;

rollback;
