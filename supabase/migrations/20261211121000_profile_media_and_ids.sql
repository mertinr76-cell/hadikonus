-- Profil kapak fotoğrafı + sayısal genel ID + depolama politikaları.

alter table public.profiles
  add column if not exists cover_url text;

create sequence if not exists public.profiles_public_id_seq
  as bigint
  start with 1000001
  increment by 1;

alter table public.profiles
  add column if not exists public_id bigint;

update public.profiles
set public_id = nextval('public.profiles_public_id_seq')
where public_id is null;

alter table public.profiles
  alter column public_id set default nextval('public.profiles_public_id_seq'),
  alter column public_id set not null;

create unique index if not exists profiles_public_id_uidx
  on public.profiles (public_id);

comment on column public.profiles.public_id is
  'Herkese görünen sayısal üye numarası. Özel kısa numara lucky_id alanındadır.';
comment on column public.profiles.cover_url is
  'Profil kapak görseli (storage public URL).';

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
      ('covers', 'covers', true),
      ('room-covers', 'room-covers', true),
      ('moments', 'moments', true),
      ('messages', 'messages', false),
      ('gifts', 'gifts', true)
    on conflict (id) do nothing;
  end if;
end
$buckets$;

do $storage_policies$
begin
  if not exists (
    select 1 from information_schema.tables
    where table_schema = 'storage' and table_name = 'objects'
  ) then
    return;
  end if;

  -- Okuma: herkese açık kovalar
  if not exists (
    select 1 from pg_policies
    where schemaname = 'storage' and tablename = 'objects' and policyname = 'public_read_media'
  ) then
    create policy public_read_media on storage.objects
      for select to anon, authenticated
      using (bucket_id in ('avatars', 'covers', 'room-covers', 'moments', 'gifts'));
  end if;

  -- Yazma: yalnızca kendi klasörüne (userId/...)
  if not exists (
    select 1 from pg_policies
    where schemaname = 'storage' and tablename = 'objects' and policyname = 'owner_write_media'
  ) then
    create policy owner_write_media on storage.objects
      for insert to authenticated
      with check (
        bucket_id in ('avatars', 'covers', 'room-covers', 'moments', 'messages', 'gifts')
        and (storage.foldername(name))[1] = auth.uid()::text
      );
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'storage' and tablename = 'objects' and policyname = 'owner_update_media'
  ) then
    create policy owner_update_media on storage.objects
      for update to authenticated
      using (
        bucket_id in ('avatars', 'covers', 'room-covers', 'moments', 'messages', 'gifts')
        and (storage.foldername(name))[1] = auth.uid()::text
      )
      with check (
        bucket_id in ('avatars', 'covers', 'room-covers', 'moments', 'messages', 'gifts')
        and (storage.foldername(name))[1] = auth.uid()::text
      );
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'storage' and tablename = 'objects' and policyname = 'owner_delete_media'
  ) then
    create policy owner_delete_media on storage.objects
      for delete to authenticated
      using (
        bucket_id in ('avatars', 'covers', 'room-covers', 'moments', 'messages', 'gifts')
        and (storage.foldername(name))[1] = auth.uid()::text
      );
  end if;
end
$storage_policies$;
