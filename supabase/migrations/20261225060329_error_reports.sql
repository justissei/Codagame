-- What learners report about an exercise. Anyone may send one, also without an
-- account; only the owner reads them, in the dashboard.
create table public.error_reports (
  id bigint generated always as identity primary key,
  user_id uuid references public.profiles on delete set null, -- null: a guest
  lesson_id text not null
    check (char_length(lesson_id) <= 100 and lesson_id ~ '^[a-z0-9-]+/[a-z0-9-]+$'),
  exercise_id text not null check (char_length(exercise_id) between 1 and 100),
  reason text not null check (reason in ('answer', 'unclear', 'typo', 'other')),
  message text check (char_length(message) <= 1000),
  answer text check (char_length(answer) <= 4000),
  created_at timestamptz not null default now()
);

create index error_reports_user_day on public.error_reports (user_id, created_at);

alter table public.error_reports enable row level security;

revoke all on public.error_reports from public, anon, authenticated;
-- Without created_at: a made-up time would dodge the daily limit.
grant insert (user_id, lesson_id, exercise_id, reason, message, answer)
  on public.error_reports to anon, authenticated;

create policy "Users send their own reports" on public.error_reports
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "Guests send reports without a name" on public.error_reports
  for insert to anon with check (user_id is null);

-- At most 20 reports a day per account, and 200 for all guests together.
-- Runs as the owner, because the sender cannot read the table.
create function public.limit_error_reports() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  since constant timestamptz := now() - interval '1 day';
  full_up boolean;
begin
  if new.user_id is null then
    full_up := (select count(*) >= 200 from public.error_reports
      where user_id is null and created_at > since);
  else
    full_up := (select count(*) >= 20 from public.error_reports
      where user_id = new.user_id and created_at > since);
  end if;
  if full_up then
    -- PostgREST answers PT429 with HTTP status 429.
    raise sqlstate 'PT429' using message = 'too many reports today';
  end if;
  return new;
end $$;

revoke execute on function public.limit_error_reports from public, anon, authenticated;

create trigger limit_error_reports before insert on public.error_reports
  for each row execute function public.limit_error_reports();
