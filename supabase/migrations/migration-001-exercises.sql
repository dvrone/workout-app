-- Run ONCE in Supabase > SQL Editor if you already ran the original schema.sql.
-- (Fresh installs: schema.sql already includes this column.)
alter table public.workouts
  add column if not exists exercises jsonb not null default '[]'::jsonb
  check (jsonb_typeof(exercises) = 'array');

-- Make the API pick up the new column immediately.
notify pgrst, 'reload schema';
