-- migration-002-profiles-leaderboard.sql

-- Profiles ---------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text check (display_name ~ '^[A-Za-z0-9_.-]{3,24}$'),
  show_on_leaderboard boolean not null default false,
  created_at timestamptz not null default now()
);

-- names are unique, ignoring case
create unique index if not exists profiles_display_name_key
  on public.profiles (lower(display_name));

alter table public.profiles enable row level security;

drop policy if exists "profiles: read own" on public.profiles;
create policy "profiles: read own" on public.profiles
  for select to authenticated
  using (id = (select auth.uid()));

drop policy if exists "profiles: insert own" on public.profiles;
create policy "profiles: insert own" on public.profiles
  for insert to authenticated
  with check (id = (select auth.uid()));

drop policy if exists "profiles: update own" on public.profiles;
create policy "profiles: update own" on public.profiles
  for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- create a profile row automatically for every new user
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = ''
as $$
begin
  insert into public.profiles (id) values (new.id) on conflict do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- backfill users who signed up before this migration
insert into public.profiles (id)
select id from auth.users
on conflict do nothing;

-- Leaderboard ------------------------------------------------------
create or replace function public.get_leaderboard(period text default 'week')
returns table (rank bigint, display_name text, workouts bigint, minutes bigint, is_me boolean)
language sql
stable
security definer set search_path = ''
as $$
  with bounds as (
    select case when period = 'week'
                then date_trunc('week', now())
                else '-infinity'::timestamptz end as since
  ),
  agg as (
    select p.id, p.display_name,
           count(*)                         as workouts,
           (sum(s.duration_seconds) / 60)   as minutes
    from public.profiles p
    join public.sessions s on s.user_id = p.id
    cross join bounds b
    where p.show_on_leaderboard
      and p.display_name is not null
      and s.created_at >= b.since
    group by p.id, p.display_name
  )
  select rank() over (order by minutes desc, workouts desc) as rank,
         display_name, workouts, minutes,
         (id = auth.uid()) as is_me
  from agg
  order by 1, 2
  limit 50;
$$;

revoke all on function public.get_leaderboard(text) from public, anon;
grant execute on function public.get_leaderboard(text) to authenticated;

-- Basic anti-cheat: no single session longer than 6 hours (new rows only)
alter table public.sessions drop constraint if exists sessions_duration_max;
alter table public.sessions
  add constraint sessions_duration_max check (duration_seconds <= 21600) not valid;