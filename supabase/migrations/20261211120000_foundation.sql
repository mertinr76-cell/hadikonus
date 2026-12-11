-- HadiKonuş temel türler.
-- Supabase'te auth şeması zaten vardır. Yerel Postgres'te yoksa,
-- migration'ların ve testlerin çalışması için küçük bir iskelet kurulur.
-- Gerçek Supabase auth.uid() fonksiyonunun üzerine yazılmaz.

create extension if not exists pgcrypto;

do $roles$
begin
  if not exists (select 1 from pg_roles where rolname = 'anon') then
    create role anon nologin noinherit;
  end if;
  if not exists (select 1 from pg_roles where rolname = 'authenticated') then
    create role authenticated nologin noinherit;
  end if;
  if not exists (select 1 from pg_roles where rolname = 'service_role') then
    create role service_role nologin noinherit bypassrls;
  end if;
end
$roles$;

create schema if not exists auth;

create table if not exists auth.users (
  id uuid primary key default gen_random_uuid(),
  email text,
  raw_user_meta_data jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

do $uid$
begin
  if not exists (
    select 1
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'auth'
      and p.proname = 'uid'
      and pg_get_function_identity_arguments(p.oid) = ''
  ) then
    execute $fn$
      create function auth.uid()
      returns uuid
      language sql
      stable
      as $body$
        select coalesce(
          nullif(current_setting('request.jwt.claim.sub', true), ''),
          (nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'sub')
        )::uuid
      $body$
    $fn$;
  end if;
end
$uid$;

create type public.app_role as enum ('user', 'super_admin');
create type public.account_standing as enum ('clear', 'suspended', 'banned');
create type public.room_role as enum ('owner', 'room_admin', 'member');
create type public.message_kind as enum ('text', 'image', 'audio', 'gift', 'system');
create type public.wallet_currency as enum ('coin', 'diamond');
create type public.ledger_reason as enum (
  'gift_sent',
  'gift_received',
  'admin_adjust',
  'refund',
  'diamond_convert',
  'daily_reward',
  'lucky_packet_sent',
  'lucky_packet_claimed',
  'lucky_packet_refund',
  'noble_purchase',
  'mall_purchase',
  'game_stake',
  'game_payout'
);
create type public.product_kind as enum (
  'bubble',
  'frame',
  'entrance',
  'room_theme',
  'lucky_id'
);
create type public.inventory_source as enum ('purchase', 'admin', 'daily', 'free');
create type public.friend_status as enum ('pending', 'accepted', 'declined', 'cancelled');
create type public.moment_kind as enum ('photo', 'text', 'audio');
create type public.pk_mode as enum ('cross_room', 'in_room');
create type public.pk_side as enum ('red', 'blue');
create type public.pk_status as enum ('live', 'finished', 'cancelled');
create type public.family_role as enum ('leader', 'elder', 'member');
create type public.bond_status as enum ('pending', 'active', 'ended');
create type public.report_target as enum ('user', 'room', 'message', 'moment');
create type public.report_status as enum ('open', 'reviewing', 'dismissed', 'actioned');
create type public.ban_scope as enum ('account', 'device', 'room');

comment on type public.app_role is
  'Platform rolü. Ajans yoktur: ya üyedir ya da her şeyi yöneten süper yöneticidir.';
comment on type public.room_role is
  'Oda içi yetki: sahip, odanın seçtiği admin, üye. Süper yönetici bu listenin dışındadır.';
