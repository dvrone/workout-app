-- supabase/migrations/migration-003-session-mood.sql
alter table public.sessions
  add column if not exists mood smallint check (mood between 1 and 5);