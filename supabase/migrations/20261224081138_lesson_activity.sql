-- Which lesson was finished on which day, repeats included. The streak and its
-- freezes are worked out from these rows on the device.
create table public.lesson_activity (
  user_id uuid not null references public.profiles on delete cascade,
  day date not null, -- the learner's local date
  lesson_id text not null
    check (char_length(lesson_id) <= 100 and lesson_id ~ '^[a-z0-9-]+/[a-z0-9-]+$'),
  goal int not null check (goal between 1 and 20), -- the daily goal back then
  primary key (user_id, day, lesson_id)
);

alter table public.lesson_activity enable row level security;

revoke all on public.lesson_activity from public, anon, authenticated;
-- Update is for lowering the goal of a day already sent. No delete.
grant select, insert, update on public.lesson_activity to authenticated;

create policy "Users read their own activity" on public.lesson_activity
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "Users add their own activity" on public.lesson_activity
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "Users change their own activity" on public.lesson_activity
  for update to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
