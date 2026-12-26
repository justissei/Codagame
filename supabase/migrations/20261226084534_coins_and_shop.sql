-- Coins ("keping"). The server alone gives and takes them: learners read their
-- own entries and buy through one function.

-- What a finished lesson pays, between two amounts. A new class needs its rows
-- here before the app that carries it is released.
create table public.coin_lessons (
  lesson_id text primary key,
  least int not null check (least > 0),
  most int not null,
  check (most >= least)
);

create table public.shop_items (
  item_id text primary key,
  price int not null check (price > 0)
);

-- Every coin that came in or went out. The balance is the sum.
create table public.coin_entries (
  user_id uuid not null references public.profiles on delete cascade,
  kind text not null check (kind in ('lesson', 'goal', 'purchase')),
  ref text not null, -- the lesson, the day or the item
  amount int not null,
  created_at timestamptz not null default now(),
  primary key (user_id, kind, ref), -- so nothing is paid or bought twice
  check ((kind = 'purchase') = (amount < 0))
);

alter table public.coin_lessons enable row level security;
alter table public.shop_items enable row level security;
alter table public.coin_entries enable row level security;

revoke all on public.coin_lessons, public.shop_items, public.coin_entries
  from public, anon, authenticated;
grant select on public.coin_entries to authenticated;

create policy "Users read their own coins" on public.coin_entries
  for select to authenticated using ((select auth.uid()) = user_id);

-- The frame around the profile photo, by its name in the app; null for none.
alter table public.profiles add column frame text
  check (char_length(frame) <= 50 and frame ~ '^[A-Za-z0-9]+$');
grant update (frame) on public.profiles to authenticated;

create function public.pay_lesson() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.coin_entries (user_id, kind, ref, amount)
  select new.user_id, 'lesson', c.lesson_id,
    c.least + floor(random() * (c.most - c.least + 1))::int
  from public.coin_lessons c where c.lesson_id = new.lesson_id
  on conflict do nothing;
  return null;
end $$;

create trigger pay_lesson after insert on public.lesson_progress
  for each row execute function public.pay_lesson();

-- The learner's date can be a day off from the server's. Older days are not
-- paid: they could be made up.
create function public.pay_goal() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  today constant date := (now() at time zone 'utc')::date;
begin
  if new.day between today - 1 and today + 1 and (
    select count(*) >= min(a.goal) from public.lesson_activity a
    join public.coin_lessons c on c.lesson_id = a.lesson_id
    where a.user_id = new.user_id and a.day = new.day
  ) then
    insert into public.coin_entries (user_id, kind, ref, amount)
    values (new.user_id, 'goal', new.day::text, 5)
    on conflict do nothing;
  end if;
  return null;
end $$;

create trigger pay_goal after insert or update on public.lesson_activity
  for each row execute function public.pay_goal();

-- [expected] is the price the learner saw. Buying the same thing again changes
-- nothing, so a lost answer can be retried.
create function public.buy_item(item text, expected int) returns void
language plpgsql security definer set search_path = '' as $$
declare
  buyer constant uuid := auth.uid();
  cost int;
begin
  -- One purchase at a time per account, or two could spend the same coins.
  perform 1 from public.profiles where id = buyer for no key update;
  if not found then
    raise insufficient_privilege using message = 'no account';
  end if;
  if exists (select 1 from public.coin_entries
      where user_id = buyer and kind = 'purchase' and ref = item) then
    return;
  end if;
  select price into cost from public.shop_items where item_id = item;
  if cost is distinct from expected or cost is null then
    raise sqlstate 'PT409' using message = 'not sold at this price';
  end if;
  if (select coalesce(sum(amount), 0) from public.coin_entries
      where user_id = buyer) < cost then
    raise sqlstate 'PT402' using message = 'not enough coins';
  end if;
  insert into public.coin_entries (user_id, kind, ref, amount)
  values (buyer, 'purchase', item, -cost);
end $$;

revoke execute on function public.pay_lesson, public.pay_goal, public.buy_item
  from public, anon, authenticated;
grant execute on function public.buy_item to authenticated;

insert into public.coin_lessons (lesson_id, least, most) values
  ('css-basics/01-what-is-css', 5, 15),
  ('css-basics/02-colors', 5, 15),
  ('css-basics/03-text', 5, 15),
  ('css-basics/04-classes', 5, 15),
  ('css-basics/05-padding-and-border', 5, 15),
  ('css-basics/06-margin', 5, 15),
  ('css-basics/07-which-rule-wins', 5, 15),
  ('css-basics/08-flexbox', 5, 15),
  ('css-basics/09-fit-every-screen', 5, 15),
  ('css-basics/project', 20, 40),
  ('html-basics/01-what-is-html', 5, 15),
  ('html-basics/02-tags-and-elements', 5, 15),
  ('html-basics/03-headings-and-paragraphs', 5, 15),
  ('html-basics/04-heading-levels', 5, 15),
  ('html-basics/05-nesting', 5, 15),
  ('html-basics/06-spaces-and-line-breaks', 5, 15),
  ('html-basics/07-lists', 5, 15),
  ('html-basics/08-attributes', 5, 15),
  ('html-basics/09-links', 5, 15),
  ('html-basics/10-images', 5, 15),
  ('html-basics/11-page-skeleton', 5, 15),
  ('html-basics/12-page-parts', 5, 15),
  ('html-basics/project', 20, 40),
  ('js-basics/01-what-is-js', 5, 15),
  ('js-basics/02-variables', 5, 15),
  ('js-basics/03-text-and-numbers', 5, 15),
  ('js-basics/04-conditions', 5, 15),
  ('js-basics/05-functions', 5, 15),
  ('js-basics/06-arrays', 5, 15),
  ('js-basics/07-loops', 5, 15),
  ('js-basics/08-change-the-page', 5, 15),
  ('js-basics/09-respond-to-taps', 5, 15),
  ('js-basics/10-read-input', 5, 15),
  ('js-basics/11-add-elements', 5, 15),
  ('js-basics/project', 20, 40);

insert into public.shop_items (item_id, price) values
  ('sticker-riak', 50),
  ('sticker-daun', 75),
  ('sticker-mercusuar', 100),
  ('sticker-matahari', 150),
  ('theme-laut', 150),
  ('theme-senja', 150),
  ('frame-garis', 100),
  ('frame-ubin', 150),
  ('frame-sinar', 200);

-- Lessons finished before there were coins are paid too, once.
insert into public.coin_entries (user_id, kind, ref, amount)
select p.user_id, 'lesson', c.lesson_id,
  c.least + floor(random() * (c.most - c.least + 1))::int
from public.lesson_progress p
join public.coin_lessons c on c.lesson_id = p.lesson_id;
