-- get_profile_card: svip/gender kolonları yoksa düşmesin.
-- Kendine hediyede cazibe çift sayılmasın.
-- Eksik SVIP / gender kolonlarını güvenceye al.

alter table public.profiles
  add column if not exists svip_points bigint not null default 0
    check (svip_points >= 0);

alter table public.profiles
  add column if not exists svip_level integer not null default 0;

alter table public.profiles
  drop constraint if exists profiles_svip_level_range;

alter table public.profiles
  add constraint profiles_svip_level_range check (svip_level between 0 and 10);

alter table public.profiles
  add column if not exists gender text not null default 'belirtilmedi';

alter table public.profiles
  drop constraint if exists profiles_gender_allowed;

alter table public.profiles
  add constraint profiles_gender_allowed
  check (gender in ('belirtilmedi', 'erkek', 'kadın', 'diğer'));

create or replace function public.badge_level_from_xp(p_xp bigint)
returns integer
language sql
immutable
as $$
  select least(
    250,
    greatest(1, floor(sqrt(greatest(coalesce(p_xp, 0), 0)::numeric / 100.0))::integer + 1)
  );
$$;

create or replace function public._award_gift_badge_xp()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_coins bigint := greatest(coalesce(new.coin_amount, 0), 0);
  v_act bigint := greatest(1, least(50, v_coins / 100));
  v_xp_bump bigint := greatest(1, v_act / 5);
begin
  -- Gönderen: zenginlik + aktiflik + hesap XP
  update public.profiles
    set wealth_xp = wealth_xp + v_coins,
        activity_xp = activity_xp + v_act,
        xp = xp + v_xp_bump,
        level = least(
          200,
          greatest(
            level,
            1 + floor(sqrt((xp + v_xp_bump)::numeric / 500.0))::integer
          )
        )
    where id = new.sender_id;

  -- Alıcı: cazibe (kendine hediyede sayılmaz) + aktiflik + hesap XP
  if new.receiver_id is distinct from new.sender_id then
    update public.profiles
      set charm_xp = charm_xp + v_coins,
          activity_xp = activity_xp + v_act,
          xp = xp + v_xp_bump,
          level = least(
            200,
            greatest(
              level,
              1 + floor(sqrt((xp + v_xp_bump)::numeric / 500.0))::integer
            )
          )
      where id = new.receiver_id;
  end if;

  return new;
end;
$$;

drop trigger if exists gift_tx_badge_xp on public.gift_transactions;
create trigger gift_tx_badge_xp
  after insert on public.gift_transactions
  for each row
  execute function public._award_gift_badge_xp();

create or replace function public.get_profile_card(p_user_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_id uuid;
  v_public_id bigint;
  v_username text;
  v_display_name text;
  v_avatar_url text;
  v_cover_url text;
  v_bio text;
  v_level integer;
  v_xp bigint;
  v_wealth_xp bigint;
  v_charm_xp bigint;
  v_activity_xp bigint;
  v_svip_level integer;
  v_svip_points bigint;
  v_gender text;
  v_lucky_id text;
  v_country_code text;
  v_role text;
  v_family jsonb;
  v_medals jsonb := '[]'::jsonb;
  v_wealth int;
  v_charm int;
  v_activity int;
begin
  select
    p.id,
    p.public_id,
    p.username,
    p.display_name,
    p.avatar_url,
    p.cover_url,
    p.bio,
    p.level,
    p.xp,
    coalesce(p.wealth_xp, 0),
    coalesce(p.charm_xp, 0),
    coalesce(p.activity_xp, 0),
    coalesce(p.svip_level, 0),
    coalesce(p.svip_points, 0),
    coalesce(p.gender, 'belirtilmedi'),
    p.lucky_id,
    coalesce(p.country_code, 'TR'),
    p.role
  into
    v_id,
    v_public_id,
    v_username,
    v_display_name,
    v_avatar_url,
    v_cover_url,
    v_bio,
    v_level,
    v_xp,
    v_wealth_xp,
    v_charm_xp,
    v_activity_xp,
    v_svip_level,
    v_svip_points,
    v_gender,
    v_lucky_id,
    v_country_code,
    v_role
  from public.profiles p
  where p.id = p_user_id;

  if v_id is null then
    raise exception 'Profil bulunamadı' using errcode = 'P0002';
  end if;

  v_wealth := public.badge_level_from_xp(v_wealth_xp);
  v_charm := public.badge_level_from_xp(v_charm_xp);
  v_activity := public.badge_level_from_xp(v_activity_xp);

  select jsonb_build_object(
    'id', f.id,
    'name', f.name,
    'level', f.level,
    'emblem_key', f.emblem_key,
    'emblem_url', f.emblem_url
  )
  into v_family
  from public.family_members fm
  join public.families f on f.id = fm.family_id
  where fm.user_id = p_user_id
  limit 1;

  if v_wealth >= 5 then
    v_medals := v_medals || jsonb_build_array(jsonb_build_object('code','wealth5','icon','💎','label','Zengin 5'));
  end if;
  if v_wealth >= 20 then
    v_medals := v_medals || jsonb_build_array(jsonb_build_object('code','wealth20','icon','👑','label','Zengin 20'));
  end if;
  if v_charm >= 5 then
    v_medals := v_medals || jsonb_build_array(jsonb_build_object('code','charm5','icon','❤️','label','Cazibe 5'));
  end if;
  if v_charm >= 20 then
    v_medals := v_medals || jsonb_build_array(jsonb_build_object('code','charm20','icon','💖','label','Cazibe 20'));
  end if;
  if v_activity >= 5 then
    v_medals := v_medals || jsonb_build_array(jsonb_build_object('code','act5','icon','⭐','label','Aktif 5'));
  end if;
  if v_activity >= 20 then
    v_medals := v_medals || jsonb_build_array(jsonb_build_object('code','act20','icon','🌟','label','Aktif 20'));
  end if;
  if v_svip_level > 0 then
    v_medals := v_medals || jsonb_build_array(jsonb_build_object('code','svip','icon','🛡️','label','SVIP'));
  end if;
  if v_family is not null then
    v_medals := v_medals || jsonb_build_array(jsonb_build_object('code','clan','icon','🏛️','label','Klan'));
  end if;
  if v_lucky_id is not null then
    v_medals := v_medals || jsonb_build_array(jsonb_build_object('code','lucky','icon','🎯','label','Özel ID'));
  end if;

  return jsonb_build_object(
    'id', v_id,
    'public_id', v_public_id,
    'username', v_username,
    'display_name', v_display_name,
    'avatar_url', v_avatar_url,
    'cover_url', v_cover_url,
    'bio', coalesce(v_bio, ''),
    'level', v_level,
    'xp', v_xp,
    'wealth_xp', v_wealth_xp,
    'charm_xp', v_charm_xp,
    'activity_xp', v_activity_xp,
    'wealth_level', v_wealth,
    'charm_level', v_charm,
    'activity_level', v_activity,
    'svip_level', v_svip_level,
    'svip_points', v_svip_points,
    'gender', v_gender,
    'lucky_id', v_lucky_id,
    'country_code', v_country_code,
    'role', v_role,
    'family', v_family,
    'medals', v_medals
  );
end;
$$;

revoke all on function public.get_profile_card(uuid) from public;
grant execute on function public.get_profile_card(uuid) to authenticated;
grant execute on function public.badge_level_from_xp(bigint) to authenticated;

-- Mevcut kendine-hediye çift cazibeyi düzelt (charm = alınan, self hariç)
update public.profiles p
set charm_xp = coalesce((
  select sum(g.coin_amount)
  from public.gift_transactions g
  where g.receiver_id = p.id
    and g.sender_id is distinct from g.receiver_id
), 0);
