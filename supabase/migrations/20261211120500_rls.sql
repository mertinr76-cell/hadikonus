-- Kim neyi görebilir.
-- Süper yönetici her satırı görür ve yönetim fonksiyonlarını çalıştırır.
-- Üye kendi cüzdanını, kendi özel mesajını ve herkese açık kartları görür.
-- Para tablolarına doğrudan yazma hakkı yoktur.

create view public.rooms_public
with (security_invoker = true) as
select
  id,
  owner_id,
  title,
  cover_url,
  announcement,
  mic_seat_count,
  is_locked,
  is_active,
  background_key,
  music_url,
  created_at,
  updated_at
from public.rooms;

comment on view public.rooms_public is
  'Oda listesi. Şifrenin şifrelenmiş hali bu görünümde yoktur.';

grant usage on schema public to anon, authenticated, service_role;

grant all on all tables in schema public to service_role;
grant all on all sequences in schema public to service_role;
grant execute on all functions in schema public to service_role;

grant select, insert, update, delete on all tables in schema public to authenticated;
grant select on all tables in schema public to anon;
grant select on public.rooms_public to anon, authenticated, service_role;

revoke insert, update, delete on public.wallets from anon, authenticated;
revoke insert, update, delete on public.wallet_transactions from anon, authenticated;
revoke insert, update, delete on public.gift_transactions from anon, authenticated;
revoke insert, update, delete on public.user_inventory from anon, authenticated;
revoke insert, update, delete on public.user_nobles from anon, authenticated;
revoke insert, update, delete on public.daily_checkins from anon, authenticated;
revoke insert, update, delete on public.lucky_packets from anon, authenticated;
revoke insert, update, delete on public.lucky_packet_claims from anon, authenticated;
revoke insert, update, delete on public.room_game_rounds from anon, authenticated;
revoke insert, update, delete on public.admin_audit_log from anon, authenticated;
revoke insert, update, delete on public.dm_threads from anon, authenticated;
revoke insert, update, delete on public.dm_messages from anon, authenticated;
revoke insert, update, delete on public.friendships from anon, authenticated;
revoke insert, update, delete on public.cp_bonds from anon, authenticated;
revoke insert, update, delete on public.pk_matches from anon, authenticated;
revoke insert, update, delete on public.families from anon, authenticated;
revoke insert, update, delete on public.family_members from anon, authenticated;
revoke insert, update, delete on public.mic_seats from anon, authenticated;
revoke insert, update, delete on public.room_members from anon, authenticated;
revoke insert, update, delete on public.bans from anon, authenticated;
revoke insert, update, delete on public.profile_visits from anon, authenticated;

revoke select (password_hash) on public.rooms from anon, authenticated;
revoke insert (password_hash) on public.rooms from anon, authenticated;
revoke update (password_hash) on public.rooms from anon, authenticated;

do $funcs$
declare
  fn regprocedure;
begin
  for fn in
    select p.oid::regprocedure
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public'
  loop
    execute format('revoke all on function %s from public', fn);
  end loop;
end
$funcs$;

grant execute on function
  public.is_super_admin(),
  public.is_active_user(uuid),
  public.is_room_member(uuid),
  public.is_room_staff(uuid),
  public.is_room_owner(uuid),
  public.room_is_visible(uuid),
  public.has_visitor_perk(uuid),
  public.is_device_banned(text),
  public.istanbul_today()
to anon, authenticated;

grant execute on function
  public.send_gift(uuid, uuid, integer, uuid, uuid),
  public.purchase_product(uuid, public.wallet_currency),
  public.equip_cosmetic(uuid),
  public.purchase_noble(text),
  public.claim_daily_reward(),
  public.convert_diamonds(bigint),
  public.create_lucky_packet(uuid, bigint, integer, integer),
  public.claim_lucky_packet(uuid),
  public.set_room_lock(uuid, text),
  public.join_room(uuid, text),
  public.leave_room(uuid),
  public.take_mic_seat(uuid, integer),
  public.leave_mic_seat(uuid),
  public.set_seat_state(uuid, integer, boolean, boolean, boolean),
  public.set_room_role(uuid, uuid, public.room_role),
  public.send_dm(uuid, public.message_kind, text, text),
  public.send_friend_request(uuid),
  public.respond_friend_request(uuid, boolean),
  public.create_family(text),
  public.join_family(uuid),
  public.start_pk(uuid, integer),
  public.add_pk_score(uuid, public.pk_side, integer),
  public.record_profile_visit(uuid),
  public.leaderboard_wealth(integer),
  public.leaderboard_popularity(integer),
  public.admin_adjust_wallet(uuid, public.wallet_currency, bigint, text),
  public.admin_set_ban(public.ban_scope, text, uuid, text, uuid, timestamptz),
  public.admin_revoke_ban(uuid),
  public.admin_grant_product(uuid, uuid, text),
  public.admin_set_lucky_id(uuid, text),
  public.admin_set_noble(uuid, text, integer)
to authenticated;

alter table public.profiles enable row level security;
alter table public.user_devices enable row level security;
alter table public.wallets enable row level security;
alter table public.wallet_transactions enable row level security;
alter table public.economy_settings enable row level security;
alter table public.rooms enable row level security;
alter table public.room_members enable row level security;
alter table public.mic_seats enable row level security;
alter table public.room_messages enable row level security;
alter table public.gifts enable row level security;
alter table public.products enable row level security;
alter table public.user_inventory enable row level security;
alter table public.noble_tiers enable row level security;
alter table public.user_nobles enable row level security;
alter table public.daily_rewards enable row level security;
alter table public.daily_checkins enable row level security;
alter table public.follows enable row level security;
alter table public.friendships enable row level security;
alter table public.blocks enable row level security;
alter table public.dm_threads enable row level security;
alter table public.dm_messages enable row level security;
alter table public.moments enable row level security;
alter table public.moment_likes enable row level security;
alter table public.moment_comments enable row level security;
alter table public.gift_transactions enable row level security;
alter table public.families enable row level security;
alter table public.family_members enable row level security;
alter table public.cp_bonds enable row level security;
alter table public.pk_matches enable row level security;
alter table public.lucky_packets enable row level security;
alter table public.lucky_packet_claims enable row level security;
alter table public.room_game_rounds enable row level security;
alter table public.profile_visits enable row level security;
alter table public.reports enable row level security;
alter table public.bans enable row level security;
alter table public.admin_audit_log enable row level security;

create policy profiles_select on public.profiles
  for select to anon, authenticated
  using (true);

create policy profiles_update on public.profiles
  for update to authenticated
  using (id = auth.uid() or public.is_super_admin())
  with check (id = auth.uid() or public.is_super_admin());

create policy profiles_delete on public.profiles
  for delete to authenticated
  using (public.is_super_admin());

create policy user_devices_select on public.user_devices
  for select to authenticated
  using (user_id = auth.uid() or public.is_super_admin());

create policy user_devices_insert on public.user_devices
  for insert to authenticated
  with check (user_id = auth.uid());

create policy user_devices_update on public.user_devices
  for update to authenticated
  using (user_id = auth.uid() or public.is_super_admin())
  with check (user_id = auth.uid() or public.is_super_admin());

create policy user_devices_delete on public.user_devices
  for delete to authenticated
  using (user_id = auth.uid() or public.is_super_admin());

create policy wallets_select on public.wallets
  for select to authenticated
  using (user_id = auth.uid() or public.is_super_admin());

create policy wallet_transactions_select on public.wallet_transactions
  for select to authenticated
  using (user_id = auth.uid() or public.is_super_admin());

create policy economy_settings_select on public.economy_settings
  for select to anon, authenticated
  using (true);

create policy economy_settings_update on public.economy_settings
  for update to authenticated
  using (public.is_super_admin())
  with check (public.is_super_admin());

create policy rooms_select on public.rooms
  for select to anon, authenticated
  using (
    is_active
    or public.is_super_admin()
    or owner_id = auth.uid()
    or public.is_room_member(id)
  );

create policy rooms_insert on public.rooms
  for insert to authenticated
  with check (
    owner_id = auth.uid()
    and public.is_active_user(auth.uid())
    and is_locked = false
    and password_hash is null
  );

create policy rooms_update on public.rooms
  for update to authenticated
  using (public.is_room_staff(id))
  with check (public.is_room_staff(id));

create policy rooms_delete on public.rooms
  for delete to authenticated
  using (public.is_room_owner(id));

create policy room_members_select on public.room_members
  for select to anon, authenticated
  using (
    public.is_super_admin()
    or user_id = auth.uid()
    or public.room_is_visible(room_id)
  );

create policy mic_seats_select on public.mic_seats
  for select to anon, authenticated
  using (public.room_is_visible(room_id));

create policy room_messages_select on public.room_messages
  for select to authenticated
  using (
    public.is_super_admin()
    or public.is_room_member(room_id)
  );

create policy room_messages_insert on public.room_messages
  for insert to authenticated
  with check (
    sender_id = auth.uid()
    and kind = 'text'
    and public.is_active_user(auth.uid())
    and public.is_room_member(room_id)
  );

create policy room_messages_delete on public.room_messages
  for delete to authenticated
  using (public.is_room_staff(room_id));

create policy gifts_select on public.gifts
  for select to anon, authenticated
  using (is_active or public.is_super_admin());

create policy gifts_write on public.gifts
  for all to authenticated
  using (public.is_super_admin())
  with check (public.is_super_admin());

create policy products_select on public.products
  for select to anon, authenticated
  using (is_active or public.is_super_admin());

create policy products_write on public.products
  for all to authenticated
  using (public.is_super_admin())
  with check (public.is_super_admin());

create policy user_inventory_select on public.user_inventory
  for select to authenticated
  using (user_id = auth.uid() or public.is_super_admin());

create policy noble_tiers_select on public.noble_tiers
  for select to anon, authenticated
  using (is_active or public.is_super_admin());

create policy noble_tiers_write on public.noble_tiers
  for all to authenticated
  using (public.is_super_admin())
  with check (public.is_super_admin());

create policy user_nobles_select on public.user_nobles
  for select to anon, authenticated
  using (true);

create policy daily_rewards_select on public.daily_rewards
  for select to anon, authenticated
  using (true);

create policy daily_rewards_write on public.daily_rewards
  for all to authenticated
  using (public.is_super_admin())
  with check (public.is_super_admin());

create policy daily_checkins_select on public.daily_checkins
  for select to authenticated
  using (user_id = auth.uid() or public.is_super_admin());

create policy follows_select on public.follows
  for select to authenticated
  using (true);

create policy follows_insert on public.follows
  for insert to authenticated
  with check (follower_id = auth.uid() and public.is_active_user(auth.uid()));

create policy follows_delete on public.follows
  for delete to authenticated
  using (follower_id = auth.uid() or public.is_super_admin());

create policy friendships_select on public.friendships
  for select to authenticated
  using (
    requester_id = auth.uid()
    or addressee_id = auth.uid()
    or public.is_super_admin()
  );

create policy blocks_select on public.blocks
  for select to authenticated
  using (blocker_id = auth.uid() or public.is_super_admin());

create policy blocks_insert on public.blocks
  for insert to authenticated
  with check (blocker_id = auth.uid());

create policy blocks_delete on public.blocks
  for delete to authenticated
  using (blocker_id = auth.uid() or public.is_super_admin());

create policy dm_threads_select on public.dm_threads
  for select to authenticated
  using (
    user_low = auth.uid()
    or user_high = auth.uid()
    or public.is_super_admin()
  );

create policy dm_messages_select on public.dm_messages
  for select to authenticated
  using (
    public.is_super_admin()
    or exists (
      select 1
      from public.dm_threads thread
      where thread.id = dm_messages.thread_id
        and (thread.user_low = auth.uid() or thread.user_high = auth.uid())
    )
  );

create policy moments_select on public.moments
  for select to anon, authenticated
  using (true);

create policy moments_insert on public.moments
  for insert to authenticated
  with check (author_id = auth.uid() and public.is_active_user(auth.uid()));

create policy moments_delete on public.moments
  for delete to authenticated
  using (author_id = auth.uid() or public.is_super_admin());

create policy moment_likes_select on public.moment_likes
  for select to authenticated
  using (true);

create policy moment_likes_insert on public.moment_likes
  for insert to authenticated
  with check (user_id = auth.uid());

create policy moment_likes_delete on public.moment_likes
  for delete to authenticated
  using (user_id = auth.uid() or public.is_super_admin());

create policy moment_comments_select on public.moment_comments
  for select to authenticated
  using (true);

create policy moment_comments_insert on public.moment_comments
  for insert to authenticated
  with check (author_id = auth.uid() and public.is_active_user(auth.uid()));

create policy moment_comments_delete on public.moment_comments
  for delete to authenticated
  using (author_id = auth.uid() or public.is_super_admin());

create policy gift_transactions_select on public.gift_transactions
  for select to authenticated
  using (
    sender_id = auth.uid()
    or receiver_id = auth.uid()
    or public.is_super_admin()
  );

create policy families_select on public.families
  for select to anon, authenticated
  using (true);

create policy family_members_select on public.family_members
  for select to anon, authenticated
  using (true);

create policy cp_bonds_select on public.cp_bonds
  for select to anon, authenticated
  using (true);

create policy pk_matches_select on public.pk_matches
  for select to authenticated
  using (public.room_is_visible(room_id));

create policy lucky_packets_select on public.lucky_packets
  for select to authenticated
  using (
    public.is_super_admin()
    or public.is_room_member(room_id)
  );

create policy lucky_packet_claims_select on public.lucky_packet_claims
  for select to authenticated
  using (user_id = auth.uid() or public.is_super_admin());

create policy room_game_rounds_select on public.room_game_rounds
  for select to authenticated
  using (
    public.is_super_admin()
    or public.is_room_member(room_id)
  );

create policy profile_visits_select on public.profile_visits
  for select to authenticated
  using (
    public.is_super_admin()
    or (profile_id = auth.uid() and public.has_visitor_perk(auth.uid()))
  );

create policy reports_select on public.reports
  for select to authenticated
  using (reporter_id = auth.uid() or public.is_super_admin());

create policy reports_insert on public.reports
  for insert to authenticated
  with check (
    reporter_id = auth.uid()
    and status = 'open'
    and reviewed_by is null
  );

create policy reports_update on public.reports
  for update to authenticated
  using (public.is_super_admin())
  with check (public.is_super_admin());

create policy bans_select on public.bans
  for select to authenticated
  using (
    public.is_super_admin()
    or user_id = auth.uid()
    or device_id in (
      select device.device_id
      from public.user_devices device
      where device.user_id = auth.uid()
    )
  );

create policy admin_audit_select on public.admin_audit_log
  for select to authenticated
  using (public.is_super_admin());

-- Supabase Storage kovaları, yalnızca o şema varsa.
do $buckets$
begin
  if exists (
    select 1
    from information_schema.tables
    where table_schema = 'storage' and table_name = 'buckets'
  ) then
    insert into storage.buckets (id, name, public)
    values
      ('avatars', 'avatars', true),
      ('room-covers', 'room-covers', true),
      ('moments', 'moments', true),
      ('messages', 'messages', false),
      ('gifts', 'gifts', true)
    on conflict (id) do nothing;
  end if;
end
$buckets$;

do $realtime$
declare
  table_name text;
begin
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    return;
  end if;

  foreach table_name in array array[
    'room_messages',
    'mic_seats',
    'room_members',
    'lucky_packets',
    'pk_matches',
    'moments'
  ]
  loop
    begin
      execute format(
        'alter publication supabase_realtime add table public.%I',
        table_name
      );
    exception
      when duplicate_object then
        null;
    end;
  end loop;
end
$realtime$;
