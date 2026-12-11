-- Sesli odalar. Koltuk sayısı 8 veya 12'dir.
-- Şifre düz yazılmaz; yalnızca hash saklanır ve üye o sütunu okuyamaz.

create table public.rooms (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles (id) on delete cascade,
  title text not null,
  cover_url text,
  announcement text not null default '',
  mic_seat_count integer not null default 8,
  is_locked boolean not null default false,
  password_hash text,
  is_active boolean not null default true,
  background_key text not null default 'night',
  music_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint rooms_title_len check (char_length(title) between 1 and 80),
  constraint rooms_announcement_len check (char_length(announcement) <= 300),
  constraint rooms_seat_count check (mic_seat_count in (8, 12)),
  constraint rooms_lock_has_secret check (
    is_locked = false or password_hash is not null
  )
);

create index rooms_owner_idx on public.rooms (owner_id);
create index rooms_active_created_idx
  on public.rooms (created_at desc)
  where is_active;

comment on table public.rooms is
  'Canlı sesli oda. Sahibi, başlığı, kapak resmi, koltuk sayısı, şifresi, arka planı ve müziği burada durur.';

create table public.room_members (
  room_id uuid not null references public.rooms (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  role public.room_role not null default 'member',
  is_muted boolean not null default false,
  joined_at timestamptz not null default now(),
  left_at timestamptz,
  primary key (room_id, user_id)
);

create index room_members_user_open_idx
  on public.room_members (user_id)
  where left_at is null;

create index room_members_room_open_idx
  on public.room_members (room_id)
  where left_at is null;

comment on table public.room_members is
  'Odada kim var ve yetkisi ne: sahip, oda admini veya üye.';

create table public.mic_seats (
  room_id uuid not null references public.rooms (id) on delete cascade,
  seat_index integer not null,
  user_id uuid references public.profiles (id) on delete set null,
  is_locked boolean not null default false,
  is_muted boolean not null default false,
  updated_at timestamptz not null default now(),
  primary key (room_id, seat_index),
  constraint mic_seats_index_range check (seat_index >= 0 and seat_index < 12)
);

create unique index mic_seats_one_user_per_room
  on public.mic_seats (room_id, user_id)
  where user_id is not null;

comment on table public.mic_seats is
  'Mikrofon koltukları. Bir kişi aynı odada tek koltuğa oturur. Koltuk kilitlenebilir.';

create table public.room_messages (
  id uuid primary key default gen_random_uuid(),
  room_id uuid not null references public.rooms (id) on delete cascade,
  sender_id uuid references public.profiles (id) on delete set null,
  kind public.message_kind not null default 'text',
  body text not null default '',
  media_path text,
  bubble_id uuid,
  created_at timestamptz not null default now(),
  constraint room_messages_payload check (
    (kind = 'text' and char_length(body) between 1 and 500)
    or (kind in ('image', 'audio') and media_path is not null)
    or kind in ('gift', 'system')
  )
);

create index room_messages_room_created_idx
  on public.room_messages (room_id, created_at desc);

comment on table public.room_messages is
  'Oda sohbeti. Yazı, resim, ses kaydı, hediye ve sistem satırları. Baloncuk o anki tasarımı hatırlar.';

create or replace function public.guard_room_secrets()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if current_user in ('anon', 'authenticated') then
    if tg_op = 'INSERT' then
      new.password_hash := null;
      new.is_locked := false;
    else
      new.password_hash := old.password_hash;
      new.is_locked := old.is_locked;
      new.owner_id := old.owner_id;
      new.mic_seat_count := old.mic_seat_count;
    end if;
  end if;
  return new;
end;
$$;

create trigger rooms_guard_secrets
  before insert or update on public.rooms
  for each row
  execute function public.guard_room_secrets();

create trigger rooms_set_updated_at
  before update on public.rooms
  for each row
  execute function public.set_updated_at();

create or replace function public.create_room_defaults()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.room_members (room_id, user_id, role)
  values (new.id, new.owner_id, 'owner');

  insert into public.mic_seats (room_id, seat_index)
  select new.id, g.seat
  from generate_series(0, new.mic_seat_count - 1) as g (seat);

  return new;
end;
$$;

create trigger rooms_create_defaults
  after insert on public.rooms
  for each row
  execute function public.create_room_defaults();
