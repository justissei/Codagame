-- Reward boxes the learner opened, one per chapter. What is inside is fixed in
-- the app and cosmetic only.
create table public.rewards (
  user_id uuid not null references public.profiles on delete cascade,
  reward_id text not null -- the chapter's id
    check (char_length(reward_id) <= 50 and reward_id ~ '^[a-z0-9-]+$'),
  earned_at timestamptz not null default now(),
  primary key (user_id, reward_id)
);

alter table public.rewards enable row level security;

revoke all on public.rewards from public, anon, authenticated;
-- An opened box stays open: no update, no delete.
grant select, insert on public.rewards to authenticated;

create policy "Users read their own rewards" on public.rewards
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "Users add their own rewards" on public.rewards
  for insert to authenticated with check ((select auth.uid()) = user_id);
