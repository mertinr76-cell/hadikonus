-- Canlı PK'yi bitirir.

create or replace function public.finish_pk(p_match_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_match public.pk_matches%rowtype;
begin
  select * into v_match
  from public.pk_matches
  where id = p_match_id
  for update;

  if not found then
    raise exception 'PK bulunamadı' using errcode = 'P0002';
  end if;
  if not public.is_room_staff(v_match.room_id) and not public.is_super_admin() then
    raise exception 'PK bitirmek için oda yetkisi gerekir' using errcode = '42501';
  end if;
  if v_match.status <> 'live' then
    return;
  end if;

  update public.pk_matches
    set status = 'finished',
        winner = case
          when red_score > blue_score then 'red'::public.pk_side
          when blue_score > red_score then 'blue'::public.pk_side
          else null
        end
    where id = p_match_id;
end;
$$;

grant execute on function public.finish_pk(uuid) to authenticated;
