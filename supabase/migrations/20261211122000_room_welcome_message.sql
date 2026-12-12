-- Odaya girişte hoş geldin sistem mesajı.

create or replace function public.join_room(p_room_id uuid, p_password text default null)
returns void
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_user uuid := auth.uid();
  v_room public.rooms%rowtype;
  v_name text;
  v_was_out boolean := false;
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

  select left_at is not null into v_was_out
  from public.room_members
  where room_id = p_room_id and user_id = v_user;

  if not found then
    v_was_out := true;
  end if;

  insert into public.room_members (room_id, user_id, role)
  values (p_room_id, v_user, 'member')
  on conflict (room_id, user_id) do update
    set left_at = null,
        joined_at = case
          when public.room_members.left_at is null then public.room_members.joined_at
          else now()
        end;

  if v_was_out then
    select coalesce(nullif(trim(display_name), ''), 'Üye')
      into v_name
    from public.profiles
    where id = v_user;

    insert into public.room_messages (room_id, sender_id, kind, body)
    values (
      p_room_id,
      v_user,
      'system',
      v_name || ' odaya hoş geldiniz'
    );
  end if;
end;
$$;

grant execute on function public.join_room(uuid, text) to authenticated;
