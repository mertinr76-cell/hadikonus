-- Profil cinsiyeti: oda mik ses çemberi ve rozet için.
alter table public.profiles
  add column if not exists gender text not null default 'belirtilmedi';

alter table public.profiles
  drop constraint if exists profiles_gender_allowed;

alter table public.profiles
  add constraint profiles_gender_allowed
  check (gender in ('belirtilmedi', 'erkek', 'kadın', 'diğer'));

comment on column public.profiles.gender is
  'Cinsiyet: belirtilmedi | erkek | kadın | diğer. Mik ses halkası rengi için kullanılır.';
