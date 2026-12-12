-- Profil kartı / Ben: Zenginlik · Cazibe · Aktiflik rozet seviyeleri.
-- Zenginlik = gönderilen hediye altını; Cazibe = alınan hediye; Aktiflik = xp (oda/sohbet/hediye).

alter table public.profiles
  add column if not exists wealth_xp bigint not null default 0
    check (wealth_xp >= 0),
  add column if not exists charm_xp bigint not null default 0
    check (charm_xp >= 0),
  add column if not exists activity_xp bigint not null default 0
    check (activity_xp >= 0),
  add column if not exists country_code text not null default 'TR'
    check (char_length(country_code) between 2 and 8);

comment on column public.profiles.wealth_xp is 'Zenginlik XP — gönderilen hediye coin toplamı';
comment on column public.profiles.charm_xp is 'Cazibe XP — alınan hediye coin toplamı';
comment on column public.profiles.activity_xp is 'Aktiflik XP — oda/sohbet/hediye etkileşimi (yıldız rozeti)';
comment on column public.profiles.country_code is 'Profil kartı ülke kodu (TR, …)';
-- LV (profiles.level/xp) ayrıdır; yıldız rozeti activity_xp kullanır.

-- XP → rozet seviyesi (1–200). level ≈ 1 + sqrt(xp/100)
create or replace function public.badge_level_from_xp(p_xp bigint)
returns integer
language sql
immutable
as $$
  select least(
    200,
    greatest(1, floor(sqrt(greatest(coalesce(p_xp, 0), 0)::numeric / 100.0))::integer + 1)
  );
$$;

create or replace function public.protect_profile_privileged_columns()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if current_user in ('anon', 'authenticated') and not public.is_super_admin() then
    if new.role is distinct from old.role
      or new.level is distinct from old.level
      or new.xp is distinct from old.xp
      or new.wealth_xp is distinct from old.wealth_xp
      or new.charm_xp is distinct from old.charm_xp
      or new.activity_xp is distinct from old.activity_xp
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

-- Hediye → zenginlik / cazibe + hafif aktiflik
create or replace function public._award_gift_badge_xp()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_coins bigint := greatest(coalesce(new.coin_amount, 0), 0);
  v_act bigint := greatest(1, least(50, v_coins / 100));
begin
  update public.profiles
    set wealth_xp = wealth_xp + v_coins,
        activity_xp = activity_xp + v_act,
        xp = xp + greatest(1, v_act / 5),
        level = least(200, greatest(level, 1 + floor(sqrt((xp + greatest(1, v_act / 5))::numeric / 500.0))::integer))
    where id = new.sender_id;

  update public.profiles
    set charm_xp = charm_xp + v_coins,
        activity_xp = activity_xp + v_act,
        xp = xp + greatest(1, v_act / 5),
        level = least(200, greatest(level, 1 + floor(sqrt((xp + greatest(1, v_act / 5))::numeric / 500.0))::integer))
    where id = new.receiver_id;

  return new;
end;
$$;

drop trigger if exists gift_tx_badge_xp on public.gift_transactions;
create trigger gift_tx_badge_xp
  after insert on public.gift_transactions
  for each row
  execute function public._award_gift_badge_xp();

-- Oda mesajı → aktiflik (spam sınırı düşük)
create or replace function public._award_message_activity_xp()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.kind in ('text', 'gift') then
    update public.profiles
      set activity_xp = activity_xp + case when new.kind = 'text' then 3 else 1 end,
          xp = xp + 1,
          level = least(200, greatest(level, 1 + floor(sqrt((xp + 1)::numeric / 500.0))::integer))
      where id = new.sender_id;
  end if;
  return new;
end;
$$;

drop trigger if exists room_messages_activity_xp on public.room_messages;
create trigger room_messages_activity_xp
  after insert on public.room_messages
  for each row
  execute function public._award_message_activity_xp();

-- Mevcut hediyelerden geri doldur
update public.profiles p
set wealth_xp = coalesce((
  select sum(g.coin_amount) from public.gift_transactions g where g.sender_id = p.id
), 0),
charm_xp = coalesce((
  select sum(g.coin_amount) from public.gift_transactions g where g.receiver_id = p.id
), 0);

-- Aktiflik XP geri doldurma: mevcut genel xp'nin bir kısmı
update public.profiles
set activity_xp = greatest(activity_xp, xp);

-- Kart için tek RPC
create or replace function public.get_profile_card(p_user_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_p public.profiles%rowtype;
  v_family jsonb;
  v_medals jsonb := '[]'::jsonb;
  v_wealth int;
  v_charm int;
  v_activity int;
begin
  select * into v_p from public.profiles where id = p_user_id;
  if not found then
    raise exception 'Profil bulunamadı' using errcode = 'P0002';
  end if;

  v_wealth := public.badge_level_from_xp(v_p.wealth_xp);
  v_charm := public.badge_level_from_xp(v_p.charm_xp);
  v_activity := public.badge_level_from_xp(v_p.activity_xp);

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

  -- Başarı madalyaları (eşik rozetleri)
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
  if v_p.svip_level > 0 then
    v_medals := v_medals || jsonb_build_array(jsonb_build_object('code','svip','icon','🛡️','label','SVIP'));
  end if;
  if v_family is not null then
    v_medals := v_medals || jsonb_build_array(jsonb_build_object('code','clan','icon','🏛️','label','Klan'));
  end if;
  if v_p.lucky_id is not null then
    v_medals := v_medals || jsonb_build_array(jsonb_build_object('code','lucky','icon','🎯','label','Özel ID'));
  end if;

  return jsonb_build_object(
    'id', v_p.id,
    'public_id', v_p.public_id,
    'username', v_p.username,
    'display_name', v_p.display_name,
    'avatar_url', v_p.avatar_url,
    'cover_url', v_p.cover_url,
    'bio', v_p.bio,
    'level', v_p.level,
    'xp', v_p.xp,
    'wealth_xp', v_p.wealth_xp,
    'charm_xp', v_p.charm_xp,
    'activity_xp', v_p.activity_xp,
    'wealth_level', v_wealth,
    'charm_level', v_charm,
    'activity_level', v_activity,
    'svip_level', v_p.svip_level,
    'svip_points', v_p.svip_points,
    'gender', v_p.gender,
    'lucky_id', v_p.lucky_id,
    'country_code', v_p.country_code,
    'role', v_p.role,
    'family', v_family,
    'medals', v_medals
  );
end;
$$;

revoke all on function public.get_profile_card(uuid) from public;
grant execute on function public.get_profile_card(uuid) to authenticated;
grant execute on function public.badge_level_from_xp(bigint) to authenticated;
