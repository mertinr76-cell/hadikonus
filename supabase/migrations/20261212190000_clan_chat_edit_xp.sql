-- Aile/klan: bio + sohbet + düzenleme + yönetici + hediye→XP

alter table public.families
  add column if not exists bio text not null default '';

alter table public.families
  alter column emblem_key set default 'crown';

update public.families set emblem_key = 'crown' where emblem_key is null;

create table if not exists public.family_messages (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references public.families (id) on delete cascade,
  sender_id uuid not null references public.profiles (id) on delete cascade,
  body text not null,
  created_at timestamptz not null default now(),
  constraint family_messages_body_len check (char_length(trim(body)) between 1 and 500)
);

create index if not exists family_messages_family_created_idx
  on public.family_messages (family_id, created_at desc);

alter table public.family_messages enable row level security;

create policy family_messages_select on public.family_messages
  for select to authenticated
  using (
    exists (
      select 1 from public.family_members m
      where m.family_id = family_messages.family_id
        and m.user_id = auth.uid()
    )
    or public.is_super_admin()
  );

revoke insert, update, delete on public.family_messages from anon, authenticated;

create or replace function public.is_family_staff(p_family_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.family_members
    where family_id = p_family_id
      and user_id = auth.uid()
      and role in ('leader', 'elder')
  ) or public.is_super_admin();
$$;

create or replace function public.update_family_profile(
  p_family_id uuid,
  p_name text default null,
  p_bio text default null,
  p_emblem_key text default null
)
returns public.families
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_role public.family_role;
  v_name text;
  v_bio text;
  v_emblem text;
  v_row public.families%rowtype;
begin
  if v_uid is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;

  select role into v_role
  from public.family_members
  where family_id = p_family_id and user_id = v_uid;
  if v_role is null or (v_role not in ('leader', 'elder') and not public.is_super_admin()) then
    raise exception 'Klanı düzenlemek için yönetici olmalısın' using errcode = '42501';
  end if;

  if p_name is not null then
    v_name := trim(p_name);
    if char_length(v_name) < 3 or char_length(v_name) > 24 then
      raise exception 'Aile adı 3 ile 24 karakter arasında olmalı' using errcode = '23514';
    end if;
  end if;
  if p_bio is not null then
    v_bio := left(trim(p_bio), 200);
  end if;
  if p_emblem_key is not null then
    v_emblem := lower(trim(p_emblem_key));
    if v_emblem not in ('crown','star','fire','moon','wolf','rose','sword','diamond') then
      raise exception 'Geçersiz klan sembolü' using errcode = '23514';
    end if;
  end if;

  update public.families
  set
    name = coalesce(v_name, name),
    bio = coalesce(v_bio, bio),
    emblem_key = coalesce(v_emblem, emblem_key)
  where id = p_family_id
  returning * into v_row;

  if not found then
    raise exception 'Aile bulunamadı' using errcode = 'P0002';
  end if;
  return v_row;
end;
$$;

create or replace function public.set_family_member_role(
  p_family_id uuid,
  p_user_id uuid,
  p_role public.family_role
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_my_role public.family_role;
  v_target public.family_role;
begin
  if v_uid is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if p_role not in ('elder', 'member') then
    raise exception 'Yalnızca yönetici veya üye atanabilir' using errcode = '23514';
  end if;

  select role into v_my_role
  from public.family_members
  where family_id = p_family_id and user_id = v_uid;
  if v_my_role is distinct from 'leader' and not public.is_super_admin() then
    raise exception 'Rol vermek için lider olmalısın' using errcode = '42501';
  end if;

  select role into v_target
  from public.family_members
  where family_id = p_family_id and user_id = p_user_id;
  if v_target is null then
    raise exception 'Üye bulunamadı' using errcode = 'P0002';
  end if;
  if v_target = 'leader' then
    raise exception 'Lider rolü değiştirilemez' using errcode = '23514';
  end if;

  update public.family_members
  set role = p_role
  where family_id = p_family_id and user_id = p_user_id;
end;
$$;

create or replace function public.leave_family()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_fam uuid;
  v_role public.family_role;
  v_new_leader uuid;
begin
  if v_uid is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;

  select family_id, role into v_fam, v_role
  from public.family_members
  where user_id = v_uid;
  if v_fam is null then
    raise exception 'Ailen yok' using errcode = 'P0002';
  end if;

  if v_role = 'leader' then
    select user_id into v_new_leader
    from public.family_members
    where family_id = v_fam and user_id <> v_uid
    order by case role when 'elder' then 0 else 1 end, joined_at
    limit 1;
    if v_new_leader is null then
      delete from public.families where id = v_fam;
      return;
    end if;
    update public.family_members set role = 'leader' where family_id = v_fam and user_id = v_new_leader;
    update public.families set leader_id = v_new_leader where id = v_fam;
  end if;

  delete from public.family_members where family_id = v_fam and user_id = v_uid;
end;
$$;

create or replace function public.send_family_message(
  p_family_id uuid,
  p_body text
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_body text := trim(p_body);
  v_id uuid;
begin
  if v_uid is null then
    raise exception 'Oturum açmanız gerekiyor' using errcode = '28000';
  end if;
  if not exists (
    select 1 from public.family_members
    where family_id = p_family_id and user_id = v_uid
  ) then
    raise exception 'Klan sohbeti için üye olmalısın' using errcode = '42501';
  end if;
  if v_body is null or char_length(v_body) < 1 or char_length(v_body) > 500 then
    raise exception 'Mesaj 1-500 karakter olmalı' using errcode = '23514';
  end if;

  insert into public.family_messages (family_id, sender_id, body)
  values (p_family_id, v_uid, v_body)
  returning id into v_id;
  return v_id;
end;
$$;

create or replace function public.add_family_xp(p_family_id uuid, p_xp bigint)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_xp bigint;
  v_level int;
begin
  if p_family_id is null or p_xp is null or p_xp <= 0 then
    return;
  end if;
  update public.families
  set xp = xp + p_xp
  where id = p_family_id
  returning xp into v_xp;
  if found then
    v_level := greatest(1, 1 + (v_xp / 10000)::int);
    update public.families set level = v_level where id = p_family_id;
  end if;
end;
$$;

-- Oda hediyesi: gönderen klan üyesiyse ve oda klan üyesine aitse XP yaz.
create or replace function public._clan_xp_from_room_gift()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_family uuid;
  v_owner uuid;
begin
  if new.room_id is null or new.coin_amount is null or new.coin_amount <= 0 then
    return new;
  end if;

  select fm.family_id into v_family
  from public.family_members fm
  where fm.user_id = new.sender_id
  limit 1;
  if v_family is null then
    return new;
  end if;

  select r.owner_id into v_owner from public.rooms r where r.id = new.room_id;
  if v_owner is null then
    return new;
  end if;

  if not exists (
    select 1 from public.family_members
    where family_id = v_family and user_id = v_owner
  ) then
    return new;
  end if;

  perform public.add_family_xp(v_family, new.coin_amount);
  return new;
end;
$$;

drop trigger if exists gift_tx_clan_xp on public.gift_transactions;
create trigger gift_tx_clan_xp
  after insert on public.gift_transactions
  for each row
  execute function public._clan_xp_from_room_gift();

revoke all on function public.update_family_profile(uuid, text, text, text) from public;
revoke all on function public.set_family_member_role(uuid, uuid, public.family_role) from public;
revoke all on function public.leave_family() from public;
revoke all on function public.send_family_message(uuid, text) from public;
revoke all on function public.add_family_xp(uuid, bigint) from public;
revoke all on function public.is_family_staff(uuid) from public;

grant execute on function public.update_family_profile(uuid, text, text, text) to authenticated;
grant execute on function public.set_family_member_role(uuid, uuid, public.family_role) to authenticated;
grant execute on function public.leave_family() to authenticated;
grant execute on function public.send_family_message(uuid, text) to authenticated;
grant execute on function public.is_family_staff(uuid) to authenticated;
