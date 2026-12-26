-- Classes whose exam the learner passed instead of doing the lessons. The app
-- decides who passed; nothing is earned by it.
create table public.class_skips (
  user_id uuid not null references public.profiles on delete cascade,
  class_id text not null
    check (char_length(class_id) <= 50 and class_id ~ '^[a-z0-9-]+$'),
  passed_at timestamptz not null default now(),
  primary key (user_id, class_id)
);

alter table public.class_skips enable row level security;

revoke all on public.class_skips from public, anon, authenticated;
-- A passed exam stays passed: no update, no delete.
grant select, insert on public.class_skips to authenticated;

create policy "Users read their own passed exams" on public.class_skips
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "Users add their own passed exams" on public.class_skips
  for insert to authenticated with check ((select auth.uid()) = user_id);
