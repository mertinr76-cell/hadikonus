-- Oda yönetimi: atma, üye susturma, oda yasağı, odayı kapatma.

create or replace function public.kick_from_room(
  p_room_id uuid,
  p_user_id uuid
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_actor uuid := auth.uid();
  v_target_role public.room_role;
begin
  if v_actor is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if not public.is_room_staff(p_room_id) then
    raise exception 'Üye atmak için oda yetkisi gerekir' using errcode = '42501';
  end if;
  if p_user_id = v_actor then
    raise exception 'Kendinizi atamazsınız' using errcode = '23514';
  end if;

  select role into v_target_role
  from public.room_members
  where room_id = p_room_id and user_id = p_user_id and left_at is null;

  if v_target_role is null then
    raise exception 'Üye bu odada değil' using errcode = 'P0002';
  end if;
  if v_target_role = 'owner' then
    raise exception 'Oda sahibi atılamaz' using errcode = '42501';
  end if;
  if v_target_role = 'room_admin' and not public.is_room_owner(p_room_id) then
    raise exception 'Oda adminini yalnızca sahip atabilir' using errcode = '42501';
  end if;

  update public.mic_seats
    set user_id = null
    where room_id = p_room_id and user_id = p_user_id;

  update public.room_members
    set left_at = now()
    where room_id = p_room_id and user_id = p_user_id and left_at is null;

  insert into public.room_messages (room_id, sender_id, kind, body)
  values (p_room_id, v_actor, 'system', 'Bir üye odadan çıkarıldı');

  perform public.write_audit(
    v_actor,
    'kick_from_room',
    'room_member',
    p_user_id,
    jsonb_build_object('room_id', p_room_id)
  );
end;
$$;

create or replace function public.mute_room_member(
  p_room_id uuid,
  p_user_id uuid,
  p_muted boolean
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_actor uuid := auth.uid();
  v_target_role public.room_role;
begin
  if v_actor is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if not public.is_room_staff(p_room_id) then
    raise exception 'Susturmak için oda yetkisi gerekir' using errcode = '42501';
  end if;

  select role into v_target_role
  from public.room_members
  where room_id = p_room_id and user_id = p_user_id and left_at is null;

  if v_target_role is null then
    raise exception 'Üye bu odada değil' using errcode = 'P0002';
  end if;
  if v_target_role = 'owner' and p_user_id <> v_actor then
    raise exception 'Oda sahibi susturulamaz' using errcode = '42501';
  end if;

  update public.room_members
    set is_muted = p_muted
    where room_id = p_room_id and user_id = p_user_id and left_at is null;

  update public.mic_seats
    set is_muted = p_muted
    where room_id = p_room_id and user_id = p_user_id;
end;
$$;

create or replace function public.ban_from_room(
  p_room_id uuid,
  p_user_id uuid,
  p_reason text default 'Oda yasağı',
  p_expires_at timestamptz default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_actor uuid := auth.uid();
  v_ban_id uuid;
  v_target_role public.room_role;
begin
  if v_actor is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if not public.is_room_staff(p_room_id) then
    raise exception 'Oda yasağı için yetki gerekir' using errcode = '42501';
  end if;
  if p_user_id = v_actor then
    raise exception 'Kendinizi yasaklayamazsınız' using errcode = '23514';
  end if;

  select role into v_target_role
  from public.room_members
  where room_id = p_room_id and user_id = p_user_id and left_at is null;

  if v_target_role = 'owner' then
    raise exception 'Oda sahibi yasaklanamaz' using errcode = '42501';
  end if;
  if v_target_role = 'room_admin' and not public.is_room_owner(p_room_id) then
    raise exception 'Oda adminini yalnızca sahip yasaklayabilir' using errcode = '42501';
  end if;

  perform public.kick_from_room(p_room_id, p_user_id);

  insert into public.bans (
    user_id, scope, room_id, reason, expires_at, created_by
  )
  values (
    p_user_id, 'room', p_room_id, coalesce(nullif(trim(p_reason), ''), 'Oda yasağı'),
    p_expires_at, v_actor
  )
  returning id into v_ban_id;

  perform public.write_audit(
    v_actor,
    'ban_from_room',
    'ban',
    v_ban_id,
    jsonb_build_object('room_id', p_room_id, 'user_id', p_user_id)
  );

  return v_ban_id;
end;
$$;

create or replace function public.close_room(p_room_id uuid)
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
  if not public.is_room_owner(p_room_id) and not public.is_super_admin() then
    raise exception 'Odayı yalnızca sahip kapatabilir' using errcode = '42501';
  end if;

  update public.mic_seats
    set user_id = null
    where room_id = p_room_id;

  update public.room_members
    set left_at = now()
    where room_id = p_room_id and left_at is null and role <> 'owner';

  update public.rooms
    set is_active = false
    where id = p_room_id;

  perform public.write_audit(
    v_actor,
    'close_room',
    'room',
    p_room_id,
    '{}'::jsonb
  );
end;
$$;

grant execute on function
  public.kick_from_room(uuid, uuid),
  public.mute_room_member(uuid, uuid, boolean),
  public.ban_from_room(uuid, uuid, text, timestamptz),
  public.close_room(uuid)
to authenticated;
