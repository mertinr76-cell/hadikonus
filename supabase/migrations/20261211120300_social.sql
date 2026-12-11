-- Mağaza, soyluluk, sosyal bağlar, aile, CP, PK ve şans paketi.
-- Oyun turları tablosu durur; kuralları 5. aşamada fonksiyonla bağlanır.
-- Kimse sahte skor veya sahte bakiye yazamasın diye para hareketi burada yoktur.

create table public.gifts (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name_tr text not null,
  name_en text not null,
  coin_price integer not null,
  diamond_rate numeric(4, 3) not null default 0.500,
  asset_key text,
  is_fullscreen boolean not null default false,
  sort_order integer not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  constraint gifts_price_positive check (coin_price > 0 and coin_price <= 1000000),
  constraint gifts_rate_range check (diamond_rate >= 0 and diamond_rate <= 1)
);

comment on table public.gifts is
  'Hediye kataloğu. Jeton karşılığı gönderilir. Elmas payı hediyeye göre değişir.';

create table public.products (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  kind public.product_kind not null,
  name_tr text not null,
  name_en text not null,
  coin_price integer not null default 0,
  diamond_price integer not null default 0,
  asset_key text,
  lucky_id text,
  is_active boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  constraint products_prices_nonnegative check (coin_price >= 0 and diamond_price >= 0),
  constraint products_lucky_id_shape check (
    (kind = 'lucky_id' and lucky_id ~ '^[A-Za-z0-9]{3,8}$')
    or (kind <> 'lucky_id' and lucky_id is null)
  )
);

create unique index products_lucky_id_uidx
  on public.products (lower(lucky_id))
  where lucky_id is not null;

comment on table public.products is
  'Mağaza: sohbet baloncuğu, avatar çerçevesi, giriş efekti, oda teması ve özel kısa numara.';

create table public.user_inventory (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  product_id uuid not null references public.products (id),
  source public.inventory_source not null default 'purchase',
  created_at timestamptz not null default now(),
  unique (user_id, product_id)
);

create index user_inventory_user_idx on public.user_inventory (user_id);

comment on table public.user_inventory is
  'Üyenin satın aldığı veya hediye edilen süs eşyaları. Her üründen bir tane tutulur.';

alter table public.profiles
  add constraint profiles_active_bubble_fkey
  foreign key (active_bubble_id) references public.products (id) on delete set null;

alter table public.profiles
  add constraint profiles_active_frame_fkey
  foreign key (active_frame_id) references public.products (id) on delete set null;

alter table public.profiles
  add constraint profiles_active_entrance_fkey
  foreign key (active_entrance_id) references public.products (id) on delete set null;

alter table public.room_messages
  add constraint room_messages_bubble_fkey
  foreign key (bubble_id) references public.products (id) on delete set null;

create table public.noble_tiers (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name_tr text not null,
  name_en text not null,
  rank integer not null unique,
  coin_price integer not null,
  duration_days integer not null default 30,
  see_visitors boolean not null default false,
  badge_key text,
  is_active boolean not null default true,
  constraint noble_rank_positive check (rank >= 1),
  constraint noble_price_positive check (coin_price > 0),
  constraint noble_duration_positive check (duration_days between 1 and 365)
);

comment on table public.noble_tiers is
  'Soylu / SVIP kademeleri. Üst kademe profil ziyaretçilerini görebilir.';

create table public.user_nobles (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  tier_id uuid not null references public.noble_tiers (id),
  starts_at timestamptz not null default now(),
  expires_at timestamptz not null
);

create index user_nobles_expires_idx on public.user_nobles (expires_at);

comment on table public.user_nobles is
  'Üyenin yürürlükteki soyluluk kartı. Süresi bitince ayrıcalıklar kapanır.';

create table public.daily_rewards (
  day_number integer primary key,
  coin_amount integer not null,
  constraint daily_rewards_day check (day_number between 1 and 7),
  constraint daily_rewards_amount check (coin_amount > 0)
);

comment on table public.daily_rewards is
  '7 günlük giriş ödülü. Gün kaçırılırsa seri 1. güne döner.';

create table public.daily_checkins (
  user_id uuid not null references public.profiles (id) on delete cascade,
  claimed_on date not null,
  day_number integer not null,
  coin_amount integer not null,
  created_at timestamptz not null default now(),
  primary key (user_id, claimed_on),
  constraint daily_checkins_day check (day_number between 1 and 7)
);

create table public.follows (
  follower_id uuid not null references public.profiles (id) on delete cascade,
  following_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (follower_id, following_id),
  constraint follows_not_self check (follower_id <> following_id)
);

create index follows_following_idx on public.follows (following_id);

comment on table public.follows is 'Takip. Arkadaşlıktan ayrıdır; onay gerekmez.';

create table public.friendships (
  requester_id uuid not null references public.profiles (id) on delete cascade,
  addressee_id uuid not null references public.profiles (id) on delete cascade,
  status public.friend_status not null default 'pending',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (requester_id, addressee_id),
  constraint friendships_not_self check (requester_id <> addressee_id)
);

create index friendships_addressee_idx on public.friendships (addressee_id, status);

comment on table public.friendships is 'Arkadaşlık isteği ve kabul edilmiş arkadaşlık.';

create table public.blocks (
  blocker_id uuid not null references public.profiles (id) on delete cascade,
  blocked_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  constraint blocks_not_self check (blocker_id <> blocked_id)
);

comment on table public.blocks is 'Engel. Engellenen kişi özel mesaj gönderemez.';

create table public.dm_threads (
  id uuid primary key default gen_random_uuid(),
  user_low uuid not null references public.profiles (id) on delete cascade,
  user_high uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (user_low, user_high),
  constraint dm_threads_ordered check (user_low < user_high)
);

create table public.dm_messages (
  id uuid primary key default gen_random_uuid(),
  thread_id uuid not null references public.dm_threads (id) on delete cascade,
  sender_id uuid not null references public.profiles (id) on delete cascade,
  kind public.message_kind not null default 'text',
  body text not null default '',
  media_path text,
  bubble_id uuid references public.products (id) on delete set null,
  created_at timestamptz not null default now(),
  constraint dm_messages_payload check (
    (kind = 'text' and char_length(body) between 1 and 2000)
    or (kind in ('image', 'audio') and media_path is not null)
    or kind in ('gift', 'system')
  )
);

create index dm_messages_thread_created_idx
  on public.dm_messages (thread_id, created_at desc);

comment on table public.dm_messages is
  'Özel mesaj. Yazı, resim veya ses kaydı. Baloncuk gönderildiği andaki tasarımı saklar.';

create table public.moments (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.profiles (id) on delete cascade,
  kind public.moment_kind not null,
  body text not null default '',
  media_path text,
  created_at timestamptz not null default now(),
  constraint moments_payload check (
    (kind = 'text' and char_length(body) between 1 and 1000)
    or (kind in ('photo', 'audio') and media_path is not null)
  )
);

create index moments_created_idx on public.moments (created_at desc);

comment on table public.moments is
  'Sosyal duvar. Fotoğraf, yazı veya ses kaydı.';

create table public.moment_likes (
  moment_id uuid not null references public.moments (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (moment_id, user_id)
);

create table public.moment_comments (
  id uuid primary key default gen_random_uuid(),
  moment_id uuid not null references public.moments (id) on delete cascade,
  author_id uuid not null references public.profiles (id) on delete cascade,
  body text not null,
  created_at timestamptz not null default now(),
  constraint moment_comments_body check (char_length(body) between 1 and 500)
);

create index moment_comments_moment_idx
  on public.moment_comments (moment_id, created_at);

create table public.gift_transactions (
  id uuid primary key default gen_random_uuid(),
  gift_id uuid not null references public.gifts (id),
  sender_id uuid not null references public.profiles (id),
  receiver_id uuid not null references public.profiles (id),
  room_id uuid references public.rooms (id) on delete set null,
  moment_id uuid references public.moments (id) on delete set null,
  quantity integer not null,
  coin_amount bigint not null,
  diamond_amount bigint not null,
  created_at timestamptz not null default now(),
  constraint gift_tx_not_self check (sender_id <> receiver_id),
  constraint gift_tx_quantity check (quantity between 1 and 999),
  constraint gift_tx_amounts check (coin_amount > 0 and diamond_amount >= 0)
);

create index gift_transactions_sender_idx
  on public.gift_transactions (sender_id, created_at desc);
create index gift_transactions_receiver_idx
  on public.gift_transactions (receiver_id, created_at desc);
create index gift_transactions_room_idx
  on public.gift_transactions (room_id, created_at desc)
  where room_id is not null;

comment on table public.gift_transactions is
  'Gönderilmiş hediye. Odada, duvarda veya doğrudan profile olabilir. CP hediyesi de buraya yazılır.';

create table public.families (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  leader_id uuid not null references public.profiles (id),
  level integer not null default 1,
  xp bigint not null default 0,
  emblem_key text,
  created_at timestamptz not null default now(),
  constraint families_name_len check (char_length(name) between 3 and 24),
  constraint families_level check (level >= 1),
  constraint families_xp check (xp >= 0)
);

create unique index families_name_lower_uidx on public.families (lower(name));

comment on table public.families is 'Aile. Adı tektir, seviyesi ve puanı birlikte büyür.';

create table public.family_members (
  family_id uuid not null references public.families (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  role public.family_role not null default 'member',
  joined_at timestamptz not null default now(),
  primary key (family_id, user_id),
  unique (user_id)
);

create table public.cp_bonds (
  id uuid primary key default gen_random_uuid(),
  user_low uuid not null references public.profiles (id) on delete cascade,
  user_high uuid not null references public.profiles (id) on delete cascade,
  status public.bond_status not null default 'active',
  gift_transaction_id uuid references public.gift_transactions (id),
  formed_at timestamptz not null default now(),
  ended_at timestamptz,
  unique (user_low, user_high),
  constraint cp_bonds_ordered check (user_low < user_high)
);

comment on table public.cp_bonds is
  'CP bağı. Özel hediye ile kurulur. Bir kişinin aynı anda tek aktif bağı olabilir.';

create or replace function public.guard_one_active_cp()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.status = 'active' and exists (
    select 1
    from public.cp_bonds bond
    where bond.status = 'active'
      and bond.id is distinct from new.id
      and (
        bond.user_low in (new.user_low, new.user_high)
        or bond.user_high in (new.user_low, new.user_high)
      )
  ) then
    raise exception 'Bir kişinin aynı anda tek CP bağı olabilir'
      using errcode = '23514';
  end if;
  return new;
end;
$$;

create trigger cp_bonds_guard_active
  before insert or update on public.cp_bonds
  for each row
  execute function public.guard_one_active_cp();

create table public.pk_matches (
  id uuid primary key default gen_random_uuid(),
  room_id uuid not null references public.rooms (id) on delete cascade,
  mode public.pk_mode not null default 'in_room',
  status public.pk_status not null default 'live',
  red_score bigint not null default 0,
  blue_score bigint not null default 0,
  started_at timestamptz not null default now(),
  ends_at timestamptz not null,
  winner public.pk_side,
  constraint pk_scores_nonnegative check (red_score >= 0 and blue_score >= 0)
);

create unique index pk_one_live_per_room
  on public.pk_matches (room_id)
  where status = 'live';

comment on table public.pk_matches is
  'Süreli PK. Kırmızı ve mavi skor yalnızca sunucu fonksiyonuyla artar.';

create table public.lucky_packets (
  id uuid primary key default gen_random_uuid(),
  room_id uuid not null references public.rooms (id) on delete cascade,
  sender_id uuid not null references public.profiles (id),
  total_coins bigint not null,
  remaining_coins bigint not null,
  total_count integer not null,
  remaining_count integer not null,
  expires_at timestamptz not null,
  created_at timestamptz not null default now(),
  constraint lucky_packets_shape check (
    total_coins >= total_count
    and total_count between 1 and 100
    and remaining_coins >= 0
    and remaining_count >= 0
    and remaining_coins <= total_coins
    and remaining_count <= total_count
  )
);

create index lucky_packets_room_idx on public.lucky_packets (room_id, created_at desc);

comment on table public.lucky_packets is
  'Şans paketi / kırmızı zarf. Jeton önce gönderenden düşer, odadakiler paylaşıp alır.';

create table public.lucky_packet_claims (
  packet_id uuid not null references public.lucky_packets (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  amount bigint not null,
  created_at timestamptz not null default now(),
  primary key (packet_id, user_id),
  constraint lucky_claims_amount check (amount > 0)
);

create table public.room_game_rounds (
  id uuid primary key default gen_random_uuid(),
  room_id uuid not null references public.rooms (id) on delete cascade,
  user_id uuid not null references public.profiles (id),
  game_code text not null,
  stake_coins bigint not null,
  payout_coins bigint not null default 0,
  result jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  constraint room_game_stake check (stake_coins > 0 and payout_coins >= 0),
  constraint room_game_code check (game_code in ('dice', 'luck'))
);

comment on table public.room_game_rounds is
  'Oda içi mini oyun turları. 5. aşamaya kadar bu tabloya üye yazamaz; sahte kazanç girilemez.';

create table public.profile_visits (
  profile_id uuid not null references public.profiles (id) on delete cascade,
  visitor_id uuid not null references public.profiles (id) on delete cascade,
  visited_at timestamptz not null default now(),
  primary key (profile_id, visitor_id),
  constraint profile_visits_not_self check (profile_id <> visitor_id)
);

comment on table public.profile_visits is
  'Profil ziyareti. Listeyi yalnızca ziyaretçi ayrıcalığı olan soylu üye görür.';

create table public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.profiles (id) on delete cascade,
  target_type public.report_target not null,
  target_id uuid not null,
  reason text not null,
  details text,
  status public.report_status not null default 'open',
  reviewed_by uuid references public.profiles (id),
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  constraint reports_reason_len check (char_length(reason) between 1 and 120)
);

create index reports_status_created_idx
  on public.reports (status, created_at desc);

comment on table public.reports is 'Şikayet. Üye açar, süper yönetici sonuçlandırır.';

create table public.bans (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references public.profiles (id) on delete cascade,
  device_id text,
  scope public.ban_scope not null,
  room_id uuid references public.rooms (id) on delete cascade,
  reason text not null,
  expires_at timestamptz,
  created_by uuid references public.profiles (id),
  created_at timestamptz not null default now(),
  revoked_at timestamptz,
  revoked_by uuid references public.profiles (id),
  constraint bans_target check (user_id is not null or device_id is not null),
  constraint bans_scope_shape check (
    (scope = 'room' and room_id is not null and user_id is not null)
    or (scope = 'account' and user_id is not null and room_id is null)
    or (scope = 'device' and device_id is not null and room_id is null)
  ),
  constraint bans_reason_len check (char_length(reason) between 1 and 300)
);

create index bans_user_active_idx
  on public.bans (user_id)
  where revoked_at is null;

create index bans_device_active_idx
  on public.bans (device_id)
  where revoked_at is null and device_id is not null;

comment on table public.bans is
  'Yasak kaydı. Hesap, cihaz veya tek oda. Süreli ya da kalıcı olabilir.';

create table public.admin_audit_log (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references public.profiles (id) on delete set null,
  action text not null,
  target_type text,
  target_id uuid,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index admin_audit_log_created_idx
  on public.admin_audit_log (created_at desc);

comment on table public.admin_audit_log is
  'Süper yöneticinin para, yasak, soyluluk ve özel numara işlemlerinin günlüğü.';
