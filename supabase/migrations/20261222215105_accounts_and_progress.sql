-- Accounts and lesson progress. Every row belongs to one user, and row level
-- security is the only thing that keeps users apart.
create table public.profiles (
  id uuid primary key references auth.users on delete cascade,
  display_name text check (char_length(display_name) <= 50),
  timezone text not null default 'Asia/Jakarta' check (char_length(timezone) <= 64),
  daily_goal_lessons int not null default 1 check (daily_goal_lessons between 1 and 20),
  reminder_time time, -- null: reminder is off
  created_at timestamptz not null default now()
);

create table public.lesson_progress (
  user_id uuid not null references public.profiles on delete cascade,
  lesson_id text not null
    check (char_length(lesson_id) <= 100 and lesson_id ~ '^[a-z0-9-]+/[a-z0-9-]+$'),
  completed_at timestamptz not null,
  xp int not null check (xp between 0 and 1000),
  primary key (user_id, lesson_id)
);

alter table public.profiles enable row level security;
alter table public.lesson_progress enable row level security;

revoke all on public.profiles, public.lesson_progress from public, anon, authenticated;
grant select, insert on public.profiles, public.lesson_progress to authenticated;
-- No update or delete on lesson_progress: a finished lesson stays finished.
grant update (display_name, timezone, daily_goal_lessons, reminder_time)
  on public.profiles to authenticated;

create policy "Users read their own profile" on public.profiles
  for select to authenticated using ((select auth.uid()) = id);
create policy "Users add their own profile" on public.profiles
  for insert to authenticated with check ((select auth.uid()) = id);
create policy "Users change their own profile" on public.profiles
  for update to authenticated
  using ((select auth.uid()) = id) with check ((select auth.uid()) = id);

create policy "Users read their own progress" on public.lesson_progress
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "Users add their own progress" on public.lesson_progress
  for insert to authenticated with check ((select auth.uid()) = user_id);
