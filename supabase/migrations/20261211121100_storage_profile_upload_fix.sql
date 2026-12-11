-- Profil medya yükleme: daha güvenilir storage politikaları.
-- foldername yerine path prefix (userId/...) kullanılır.
-- Not: storage.objects RLS'yi açmak için owner gerekir; zaten açıksa dokunma.

do $fix$
begin
  if not exists (
    select 1 from information_schema.tables
    where table_schema = 'storage' and table_name = 'objects'
  ) then
    return;
  end if;

  if exists (
    select 1 from pg_policies
    where schemaname = 'storage' and tablename = 'objects'
      and policyname = 'owner_write_media'
  ) then
    drop policy owner_write_media on storage.objects;
  end if;
  if exists (
    select 1 from pg_policies
    where schemaname = 'storage' and tablename = 'objects'
      and policyname = 'owner_update_media'
  ) then
    drop policy owner_update_media on storage.objects;
  end if;
  if exists (
    select 1 from pg_policies
    where schemaname = 'storage' and tablename = 'objects'
      and policyname = 'owner_delete_media'
  ) then
    drop policy owner_delete_media on storage.objects;
  end if;

  create policy owner_write_media on storage.objects
    for insert to authenticated
    with check (
      bucket_id in ('avatars', 'covers', 'room-covers', 'moments', 'messages', 'gifts')
      and name like (auth.uid()::text || '/%')
    );

  create policy owner_update_media on storage.objects
    for update to authenticated
    using (
      bucket_id in ('avatars', 'covers', 'room-covers', 'moments', 'messages', 'gifts')
      and name like (auth.uid()::text || '/%')
    )
    with check (
      bucket_id in ('avatars', 'covers', 'room-covers', 'moments', 'messages', 'gifts')
      and name like (auth.uid()::text || '/%')
    );

  create policy owner_delete_media on storage.objects
    for delete to authenticated
    using (
      bucket_id in ('avatars', 'covers', 'room-covers', 'moments', 'messages', 'gifts')
      and name like (auth.uid()::text || '/%')
    );
end
$fix$;
