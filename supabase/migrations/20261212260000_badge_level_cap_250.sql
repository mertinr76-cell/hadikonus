-- Zenginlik / Cazibe / Aktiflik rozet tavanı 250.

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

-- get_profile_card aynı fonksiyonu kullandığı için seviye tavanı otomatik 250 olur.
grant execute on function public.badge_level_from_xp(bigint) to authenticated;
