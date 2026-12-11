-- İnsanlar, cihazlar ve para.
-- Jeton satın alınan paradır. Elmas, hediye alınca kazanılan paradır.
-- Bakiyeyi kimse tabloyu elle değiştirerek oynatamaz; güvenli fonksiyonlar yazar.

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  username text,
  display_name text not null default 'Üye',
  avatar_url text,
  bio text not null default '',
  role public.app_role not null default 'user',
  level integer not null default 1,
  xp bigint not null default 0,
  standing public.account_standing not null default 'clear',
  banned_until timestamptz,
  ban_reason text,
  lucky_id text,
  active_bubble_id uuid,
  active_frame_id uuid,
  active_entrance_id uuid,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  last_seen_at timestamptz,
  constraint profiles_username_format check (
    username is null or username ~ '^[A-Za-z0-9_]{3,24}$'
  ),
  constraint profiles_display_name_len check (char_length(display_name) between 1 and 40),
  constraint profiles_bio_len check (char_length(bio) <= 280),
  constraint profiles_level_range check (level between 1 and 200),
  constraint profiles_xp_nonnegative check (xp >= 0),
  constraint profiles_lucky_id_format check (
    lucky_id is null or lucky_id ~ '^[A-Za-z0-9]{3,8}$'
  )
);

create unique index profiles_username_lower_uidx
  on public.profiles (lower(username))
  where username is not null;

create unique index profiles_lucky_id_uidx
  on public.profiles (lower(lucky_id))
  where lucky_id is not null;

create index profiles_role_admin_idx
  on public.profiles (role)
  where role = 'super_admin';

comment on table public.profiles is
  'Her üyenin kartı. Giriş hesabına bağlıdır. Rol, yasak, seviye ve takılı süs eşyaları burada durur.';

create table public.user_devices (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  device_id text not null,
  platform text not null default 'unknown',
  last_seen_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  constraint user_devices_id_len check (char_length(device_id) between 4 and 200),
  unique (user_id, device_id)
);

create index user_devices_device_idx on public.user_devices (device_id);

comment on table public.user_devices is
  'Üyenin telefon kimliği. Süper yönetici bir cihazı yasaklayınca aynı telefonla yeni hesap da giremez.';

create table public.wallets (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  coin_balance bigint not null default 0,
  diamond_balance bigint not null default 0,
  updated_at timestamptz not null default now(),
  constraint wallets_coin_nonnegative check (coin_balance >= 0),
  constraint wallets_diamond_nonnegative check (diamond_balance >= 0)
);

comment on table public.wallets is
  'Cüzdan. coin_balance jeton, diamond_balance elmastır. İkisi de sıfırın altına inemez.';

create table public.wallet_transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  currency public.wallet_currency not null,
  amount bigint not null,
  balance_after bigint not null,
  reason public.ledger_reason not null,
  reference_type text,
  reference_id uuid,
  note text,
  created_by uuid references public.profiles (id),
  created_at timestamptz not null default now(),
  constraint wallet_transactions_amount_nonzero check (amount <> 0),
  constraint wallet_transactions_balance_nonnegative check (balance_after >= 0)
);

create index wallet_transactions_user_created_idx
  on public.wallet_transactions (user_id, created_at desc);

comment on table public.wallet_transactions is
  'Para günlüğü. Her jeton ve elmas hareketinin nedeni ve işlem sonrası bakiyesi yazılır. Silinerek tarih değiştirilmez.';

create table public.economy_settings (
  id boolean primary key default true,
  diamond_to_coin_rate numeric(8, 4) not null default 0.1000,
  updated_at timestamptz not null default now(),
  constraint economy_settings_singleton check (id),
  constraint economy_settings_rate check (
    diamond_to_coin_rate > 0 and diamond_to_coin_rate <= 1
  )
);

insert into public.economy_settings (id) values (true);

comment on table public.economy_settings is
  'Tek satırlık ekonomi ayarı. Varsayılan: 10 elmas = 1 jeton.';

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create or replace function public.is_super_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.profiles
    where id = auth.uid()
      and role = 'super_admin'
      and standing = 'clear'
  );
$$;

create or replace function public.is_active_user(p_user uuid default auth.uid())
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = p_user
      and (
        p.standing = 'clear'
        or (p.banned_until is not null and p.banned_until <= now())
      )
  );
$$;

create or replace function public.protect_profile_privileged_columns()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  -- Uygulama "authenticated" rolüyle gelir. Süper yönetici bile o roldedir;
  -- ayrıcalıklı alanlar yalnızca güvenlik fonksiyonları veya SQL editörüyle değişir.
  if current_user in ('anon', 'authenticated') and not public.is_super_admin() then
    if new.role is distinct from old.role
      or new.level is distinct from old.level
      or new.xp is distinct from old.xp
      or new.standing is distinct from old.standing
      or new.banned_until is distinct from old.banned_until
      or new.ban_reason is distinct from old.ban_reason
      or new.lucky_id is distinct from old.lucky_id
      or new.active_bubble_id is distinct from old.active_bubble_id
      or new.active_frame_id is distinct from old.active_frame_id
      or new.active_entrance_id is distinct from old.active_entrance_id
    then
      raise exception 'Bu bilgiyi kendin değiştiremezsin'
        using errcode = '42501';
    end if;
  end if;
  return new;
end;
$$;

create trigger profiles_protect_privileged
  before update on public.profiles
  for each row
  execute function public.protect_profile_privileged_columns();

create trigger profiles_set_updated_at
  before update on public.profiles
  for each row
  execute function public.set_updated_at();

create trigger wallets_set_updated_at
  before update on public.wallets
  for each row
  execute function public.set_updated_at();

create trigger economy_settings_set_updated_at
  before update on public.economy_settings
  for each row
  execute function public.set_updated_at();

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_display text;
  v_username text;
begin
  v_display := coalesce(
    nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''),
    nullif(split_part(coalesce(new.email, ''), '@', 1), ''),
    'Üye'
  );
  v_display := left(v_display, 40);
  if char_length(v_display) < 1 then
    v_display := 'Üye';
  end if;

  v_username := nullif(trim(new.raw_user_meta_data ->> 'username'), '');
  if v_username is not null and v_username !~ '^[A-Za-z0-9_]{3,24}$' then
    v_username := null;
  end if;

  begin
    insert into public.profiles (id, username, display_name)
    values (new.id, v_username, v_display);
  exception
    when unique_violation then
      insert into public.profiles (id, display_name)
      values (new.id, v_display);
  end;

  insert into public.wallets (user_id) values (new.id);
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row
  execute function public.handle_new_user();
