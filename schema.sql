-- Run in Supabase > SQL Editor

create table if not exists public.workouts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 80),
  warmup_seconds int not null default 10 check (warmup_seconds between 0 and 600),
  rounds int not null check (rounds between 1 and 100),
  work_seconds int not null check (work_seconds between 1 and 3600),
  rest_seconds int not null default 0 check (rest_seconds between 0 and 3600),
  exercises jsonb not null default '[]'::jsonb
    check (jsonb_typeof(exercises) = 'array' and jsonb_array_length(exercises) <= 30),
  created_at timestamptz not null default now()
);

create table if not exists public.sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  workout_id uuid references public.workouts(id) on delete set null,
  workout_name text not null check (char_length(workout_name) between 1 and 80),
  duration_seconds int not null check (duration_seconds >= 0),
  rounds_completed int not null default 0 check (rounds_completed >= 0),
  completed boolean not null default true,
  created_at timestamptz not null default now()
);

create index if not exists workouts_user_idx on public.workouts(user_id, created_at desc);
create index if not exists sessions_user_idx on public.sessions(user_id, created_at desc);
create index if not exists sessions_workout_idx on public.sessions(workout_id) where workout_id is not null;

alter table public.workouts enable row level security;
alter table public.sessions enable row level security;

drop policy if exists "workouts: own rows" on public.workouts;
create policy "workouts: own rows" on public.workouts
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

drop policy if exists "sessions: own rows" on public.sessions;
create policy "sessions: own rows" on public.sessions
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
