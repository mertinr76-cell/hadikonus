-- Klan görseli/GIF: families.emblem_url + storage.

alter table public.families
  add column if not exists emblem_url text;

create or replace function public.update_family_profile(
  p_family_id uuid,
  p_name text default null,
  p_bio text default null,
  p_emblem_key text default null,
  p_emblem_url text default null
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
  v_url text;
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
  if p_emblem_url is not null then
    v_url := nullif(trim(p_emblem_url), '');
    if v_url is not null and char_length(v_url) > 800 then
      raise exception 'Görsel URL çok uzun' using errcode = '23514';
    end if;
  end if;

  update public.families
  set
    name = coalesce(v_name, name),
    bio = coalesce(v_bio, bio),
    emblem_key = coalesce(v_emblem, emblem_key),
    emblem_url = case
      when p_emblem_url is null then emblem_url
      else v_url
    end
  where id = p_family_id
  returning * into v_row;

  if not found then
    raise exception 'Aile bulunamadı' using errcode = 'P0002';
  end if;
  return v_row;
end;
$$;

revoke all on function public.update_family_profile(uuid, text, text, text, text) from public;
grant execute on function public.update_family_profile(uuid, text, text, text, text) to authenticated;

-- Eski 4 argümanlı imza varsa kaldır (yenisi 5 argüman).
do $$
begin
  drop function if exists public.update_family_profile(uuid, text, text, text);
exception when others then
  null;
end $$;

-- covers bucket zaten public; GIF de kabul (image/gif).
