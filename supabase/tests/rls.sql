-- Row level security tests. Everything runs in one transaction and is rolled
-- back, so it leaves no rows behind. A failing case raises and stops the run.
begin;

-- Real guest reports of today would use up the limit tested below.
delete from public.error_reports where user_id is null;

insert into auth.users (id, aud, role, email) values
  ('00000000-0000-4000-8000-00000000000a', 'authenticated', 'authenticated', 'rls-a@example.com'),
  ('00000000-0000-4000-8000-00000000000b', 'authenticated', 'authenticated', 'rls-b@example.com');

-- Passes only when the statement fails with this SQLSTATE.
create function public.expect_error(statement text, state text) returns void
language plpgsql as $$
begin
  begin
    execute statement;
  exception when others then
    if sqlstate = state then return; end if;
    raise exception 'expected %, got % (%) for: %', state, sqlstate, sqlerrm, statement;
  end;
  raise exception 'expected %, but it was allowed: %', state, statement;
end $$;

-- Passes only when the statement touches or returns this many rows.
create function public.expect_rows(statement text, expected int) returns void
language plpgsql as $$
declare n int;
begin
  execute statement;
  get diagnostics n = row_count;
  if n <> expected then
    raise exception 'expected % rows, got % for: %', expected, n, statement;
  end if;
end $$;

grant execute on function public.expect_error, public.expect_rows to anon, authenticated;

-- B has a profile and one finished lesson.
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-00000000000b","role":"authenticated"}', true);
select public.expect_rows($$insert into public.profiles (id) values ('00000000-0000-4000-8000-00000000000b')$$, 1);
select public.expect_rows($$insert into public.lesson_progress values ('00000000-0000-4000-8000-00000000000b', 'a/01', now(), 10)$$, 1);
select public.expect_rows($$insert into public.lesson_activity values ('00000000-0000-4000-8000-00000000000b', '2026-01-01', 'a/01', 1)$$, 1);

select public.expect_rows($$insert into public.rewards (user_id, reward_id) values ('00000000-0000-4000-8000-00000000000b', 'html-basics')$$, 1);
select public.expect_rows($$insert into public.class_skips (user_id, class_id) values ('00000000-0000-4000-8000-00000000000b', 'html-basics')$$, 1);

-- From here on, A.
select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-00000000000a","role":"authenticated"}', true);

-- A can add their own rows.
select public.expect_rows($$insert into public.profiles (id) values ('00000000-0000-4000-8000-00000000000a')$$, 1);
select public.expect_rows($$insert into public.lesson_progress values ('00000000-0000-4000-8000-00000000000a', 'a/01', '2026-01-01T00:00:00Z', 10)$$, 1);

-- The same lesson again changes nothing.
select public.expect_rows($$insert into public.lesson_progress values ('00000000-0000-4000-8000-00000000000a', 'a/01', '2026-02-02T00:00:00Z', 10) on conflict (user_id, lesson_id) do nothing$$, 0);
select public.expect_rows($$select 1 from public.lesson_progress where completed_at = '2026-01-01T00:00:00Z'$$, 1);

-- A sees only A.
select public.expect_rows($$select 1 from public.lesson_progress$$, 1);
select public.expect_rows($$select 1 from public.profiles$$, 1);
select public.expect_rows($$select 1 from public.lesson_progress where user_id = '00000000-0000-4000-8000-00000000000b'$$, 0);

-- A cannot write as B.
select public.expect_error($$insert into public.lesson_progress values ('00000000-0000-4000-8000-00000000000b', 'a/02', now(), 10)$$, '42501');
select public.expect_error($$insert into public.profiles (id) values ('00000000-0000-4000-8000-00000000000b')$$, '42501');
select public.expect_rows($$update public.profiles set display_name = 'x' where id = '00000000-0000-4000-8000-00000000000b'$$, 0);
select public.expect_error($$update public.profiles set id = '00000000-0000-4000-8000-00000000000b'$$, '42501');

-- A can change their own profile, but a finished lesson stays finished.
select public.expect_rows($$update public.profiles set display_name = 'x'$$, 1);
select public.expect_rows($$update public.profiles set photo = 'firstTile'$$, 1);
select public.expect_rows($$update public.profiles set photo = 'x' where id = '00000000-0000-4000-8000-00000000000b'$$, 0);
select public.expect_error($$update public.lesson_progress set xp = 1000$$, '42501');
select public.expect_error($$delete from public.lesson_progress$$, '42501');
select public.expect_error($$delete from public.profiles$$, '42501');

-- Activity: A adds and changes their own, and never reaches B's.
select public.expect_rows($$insert into public.lesson_activity values ('00000000-0000-4000-8000-00000000000a', '2026-01-01', 'a/01', 3)$$, 1);
select public.expect_rows($$insert into public.lesson_activity values ('00000000-0000-4000-8000-00000000000a', '2026-01-01', 'a/01', 1)
  on conflict (user_id, day, lesson_id) do update set goal = excluded.goal$$, 1);
select public.expect_rows($$select 1 from public.lesson_activity where goal = 1$$, 1);
select public.expect_rows($$select 1 from public.lesson_activity where user_id = '00000000-0000-4000-8000-00000000000b'$$, 0);
select public.expect_rows($$update public.lesson_activity set goal = 2 where user_id = '00000000-0000-4000-8000-00000000000b'$$, 0);
select public.expect_error($$update public.lesson_activity set user_id = '00000000-0000-4000-8000-00000000000b'$$, '42501');
select public.expect_error($$insert into public.lesson_activity values ('00000000-0000-4000-8000-00000000000b', '2026-01-02', 'a/01', 1)$$, '42501');
select public.expect_error($$delete from public.lesson_activity$$, '42501');

-- Rewards: A adds their own, sees no others, and an opened box stays open.
select public.expect_rows($$insert into public.rewards (user_id, reward_id) values ('00000000-0000-4000-8000-00000000000a', 'html-basics')$$, 1);
select public.expect_rows($$insert into public.rewards (user_id, reward_id) values ('00000000-0000-4000-8000-00000000000a', 'html-basics') on conflict (user_id, reward_id) do nothing$$, 0);
select public.expect_rows($$select 1 from public.rewards$$, 1);
select public.expect_error($$insert into public.rewards (user_id, reward_id) values ('00000000-0000-4000-8000-00000000000b', 'css-basics')$$, '42501');
select public.expect_error($$update public.rewards set reward_id = 'css-basics'$$, '42501');
select public.expect_error($$delete from public.rewards$$, '42501');

-- Coins: paid once per lesson, within its limits, and only for real lessons.
select public.expect_rows($$select 1 from public.coin_entries$$, 0);
select public.expect_rows($$insert into public.lesson_progress values ('00000000-0000-4000-8000-00000000000a', 'html-basics/01-what-is-html', now(), 10), ('00000000-0000-4000-8000-00000000000a', 'html-basics/project', now(), 50)$$, 2);
select public.expect_rows($$insert into public.lesson_progress values ('00000000-0000-4000-8000-00000000000a', 'html-basics/project', now(), 50) on conflict (user_id, lesson_id) do nothing$$, 0);
select public.expect_rows($$select 1 from public.coin_entries$$, 2);
select public.expect_rows($$select 1 from public.coin_entries where ref = 'html-basics/project' and amount between 20 and 40$$, 1);
select public.expect_rows($$select 1 from public.coin_entries where ref = 'html-basics/01-what-is-html' and amount between 5 and 15$$, 1);

-- The daily goal: once it is met, once a day, and not for old days.
select public.expect_rows($$insert into public.lesson_activity values ('00000000-0000-4000-8000-00000000000a', (now() at time zone 'utc')::date, 'html-basics/01-what-is-html', 2)$$, 1);
select public.expect_rows($$select 1 from public.coin_entries where kind = 'goal'$$, 0);
select public.expect_rows($$insert into public.lesson_activity values
  ('00000000-0000-4000-8000-00000000000a', (now() at time zone 'utc')::date, 'html-basics/project', 2),
  ('00000000-0000-4000-8000-00000000000a', (now() at time zone 'utc')::date, 'html-basics/07-lists', 2),
  ('00000000-0000-4000-8000-00000000000a', (now() at time zone 'utc')::date - 2, 'html-basics/07-lists', 1),
  ('00000000-0000-4000-8000-00000000000a', (now() at time zone 'utc')::date - 1, 'a/02', 1)$$, 4);
select public.expect_rows($$select 1 from public.coin_entries where kind = 'goal' and amount = 5$$, 1);
select public.expect_rows($$select 1 from public.coin_entries where kind = 'goal'$$, 1);

-- Nobody writes coins themselves, or reads the lists behind them.
select public.expect_error($$insert into public.coin_entries (user_id, kind, ref, amount) values ('00000000-0000-4000-8000-00000000000a', 'goal', 'x', 999)$$, '42501');
select public.expect_error($$update public.coin_entries set amount = 999$$, '42501');
select public.expect_error($$delete from public.coin_entries$$, '42501');
select public.expect_error($$select 1 from public.shop_items$$, '42501');
select public.expect_error($$select 1 from public.coin_lessons$$, '42501');

-- Buying: at the price shown, within the balance, once.
select public.expect_error($$select public.buy_item('sticker-riak', 1)$$, 'PT409');
select public.expect_error($$select public.buy_item('nothing', 50)$$, 'PT409');
select public.expect_error($$select public.buy_item('nothing', null)$$, 'PT409');
select public.expect_error($$select public.buy_item('frame-sinar', 200)$$, 'PT402');
reset role;
insert into public.coin_entries (user_id, kind, ref, amount) values
  ('00000000-0000-4000-8000-00000000000a', 'goal', 'gift', 50),
  ('00000000-0000-4000-8000-00000000000b', 'goal', 'gift', 7);
set local role authenticated;
select public.buy_item('sticker-riak', 50);
select public.buy_item('sticker-riak', 50);
select public.expect_rows($$select 1 from public.coin_entries where kind = 'purchase' and ref = 'sticker-riak' and amount = -50$$, 1);
select public.expect_rows($$select 1 from public.coin_entries where user_id = '00000000-0000-4000-8000-00000000000b'$$, 0);
select public.expect_rows($$select sum(amount) from public.coin_entries having sum(amount) between 30 and 60$$, 1);
select public.expect_rows($$update public.profiles set frame = 'garis'$$, 1);
select public.expect_error($$update public.profiles set frame = 'https://a.b/c.png'$$, '23514');
select public.expect_rows($$update public.profiles set role = 'backend', bio = repeat('x', 150), stickers = 'html,week,riak,js'$$, 1);
select public.expect_error($$update public.profiles set role = 'admin'$$, '23514');
select public.expect_error($$update public.profiles set bio = repeat('x', 151)$$, '23514');
select public.expect_error($$update public.profiles set stickers = 'a,b,c,d,e'$$, '23514');
select public.expect_error($$update public.profiles set stickers = 'a, b'$$, '23514');
select public.expect_error($$update public.profiles set stickers = null$$, '23502');

-- Passed exams: the same rules as rewards.
select public.expect_rows($$select 1 from public.class_skips$$, 0);
select public.expect_rows($$insert into public.class_skips (user_id, class_id) values ('00000000-0000-4000-8000-00000000000a', 'html-basics')$$, 1);
select public.expect_rows($$insert into public.class_skips (user_id, class_id) values ('00000000-0000-4000-8000-00000000000a', 'html-basics') on conflict (user_id, class_id) do nothing$$, 0);
select public.expect_rows($$select 1 from public.class_skips$$, 1);
select public.expect_error($$insert into public.class_skips (user_id, class_id) values ('00000000-0000-4000-8000-00000000000b', 'css-basics')$$, '42501');
select public.expect_error($$update public.class_skips set class_id = 'css-basics'$$, '42501');
select public.expect_error($$delete from public.class_skips$$, '42501');

-- Values outside the limits are refused.
select public.expect_error($$insert into public.class_skips (user_id, class_id) values ('00000000-0000-4000-8000-00000000000a', 'Bukan Bab')$$, '23514');
select public.expect_error($$insert into public.class_skips (user_id, class_id) values ('00000000-0000-4000-8000-00000000000a', repeat('a', 51))$$, '23514');
select public.expect_error($$insert into public.rewards (user_id, reward_id) values ('00000000-0000-4000-8000-00000000000a', 'Bukan Bab')$$, '23514');
select public.expect_error($$insert into public.rewards (user_id, reward_id) values ('00000000-0000-4000-8000-00000000000a', repeat('a', 51))$$, '23514');
select public.expect_error($$insert into public.lesson_activity values ('00000000-0000-4000-8000-00000000000a', '2026-01-02', 'a/01', 0)$$, '23514');
select public.expect_error($$insert into public.lesson_activity values ('00000000-0000-4000-8000-00000000000a', '2026-01-02', 'x', 1)$$, '23514');
select public.expect_error($$insert into public.lesson_progress values ('00000000-0000-4000-8000-00000000000a', 'x', now(), 10)$$, '23514');
select public.expect_error($$insert into public.lesson_progress values ('00000000-0000-4000-8000-00000000000a', 'a/' || repeat('b', 99), now(), 10)$$, '23514');
select public.expect_error($$insert into public.lesson_progress values ('00000000-0000-4000-8000-00000000000a', 'a/02', now(), 1001)$$, '23514');
select public.expect_error($$insert into public.lesson_progress values ('00000000-0000-4000-8000-00000000000a', 'a/02', now(), -1)$$, '23514');
select public.expect_error($$update public.profiles set daily_goal_lessons = 0$$, '23514');
select public.expect_error($$update public.profiles set display_name = repeat('x', 51)$$, '23514');
select public.expect_error($$update public.profiles set photo = repeat('x', 51)$$, '23514');
select public.expect_error($$update public.profiles set photo = 'https://a.b/c.png'$$, '23514');

-- Reports: A sends their own and nobody reads them back. The time is the
-- server's, or the daily limit could be dodged.
select public.expect_rows($$insert into public.error_reports (user_id, lesson_id, exercise_id, reason, message, answer) values ('00000000-0000-4000-8000-00000000000a', 'a/01', 'q1', 'answer', 'x', '<p>')$$, 1);
select public.expect_error($$select 1 from public.error_reports$$, '42501');
select public.expect_error($$update public.error_reports set message = 'y'$$, '42501');
select public.expect_error($$delete from public.error_reports$$, '42501');
select public.expect_error($$insert into public.error_reports (user_id, lesson_id, exercise_id, reason) values ('00000000-0000-4000-8000-00000000000b', 'a/01', 'q1', 'typo')$$, '42501');
select public.expect_error($$insert into public.error_reports (lesson_id, exercise_id, reason) values ('a/01', 'q1', 'typo')$$, '42501');
select public.expect_error($$insert into public.error_reports (user_id, lesson_id, exercise_id, reason, created_at) values ('00000000-0000-4000-8000-00000000000a', 'a/01', 'q1', 'typo', '2020-01-01')$$, '42501');
select public.expect_error($$insert into public.error_reports (user_id, lesson_id, exercise_id, reason) values ('00000000-0000-4000-8000-00000000000a', 'x', 'q1', 'typo')$$, '23514');
select public.expect_error($$insert into public.error_reports (user_id, lesson_id, exercise_id, reason) values ('00000000-0000-4000-8000-00000000000a', 'a/01', '', 'typo')$$, '23514');
select public.expect_error($$insert into public.error_reports (user_id, lesson_id, exercise_id, reason) values ('00000000-0000-4000-8000-00000000000a', 'a/01', 'q1', 'x')$$, '23514');
select public.expect_error($$insert into public.error_reports (user_id, lesson_id, exercise_id, reason, message) values ('00000000-0000-4000-8000-00000000000a', 'a/01', 'q1', 'typo', repeat('x', 1001))$$, '23514');
select public.expect_error($$insert into public.error_reports (user_id, lesson_id, exercise_id, reason, answer) values ('00000000-0000-4000-8000-00000000000a', 'a/01', 'q1', 'typo', repeat('x', 4001))$$, '23514');
-- 20 a day: 19 more fit, also when sent at once.
select public.expect_error($$insert into public.error_reports (user_id, lesson_id, exercise_id, reason) select '00000000-0000-4000-8000-00000000000a', 'a/01', 'q1', 'typo' from generate_series(1, 20)$$, 'PT429');
select public.expect_rows($$insert into public.error_reports (user_id, lesson_id, exercise_id, reason) select '00000000-0000-4000-8000-00000000000a', 'a/01', 'q1', 'typo' from generate_series(1, 19)$$, 19);
select public.expect_error($$insert into public.error_reports (user_id, lesson_id, exercise_id, reason) values ('00000000-0000-4000-8000-00000000000a', 'a/01', 'q1', 'typo')$$, 'PT429');
-- A day later there is room again.
reset role;
update public.error_reports set created_at = now() - interval '25 hours' where user_id = '00000000-0000-4000-8000-00000000000a';
set local role authenticated;
select public.expect_rows($$insert into public.error_reports (user_id, lesson_id, exercise_id, reason) values ('00000000-0000-4000-8000-00000000000a', 'a/01', 'q1', 'typo')$$, 1);

-- Without signing in there is no access, except to send a report.
set local role anon;
select set_config('request.jwt.claims', '{"role":"anon"}', true);
select public.expect_error($$select 1 from public.profiles$$, '42501');
select public.expect_error($$select 1 from public.lesson_progress$$, '42501');
select public.expect_error($$select 1 from public.lesson_activity$$, '42501');
select public.expect_error($$select 1 from public.rewards$$, '42501');
select public.expect_error($$select 1 from public.class_skips$$, '42501');
select public.expect_error($$select 1 from public.coin_entries$$, '42501');
select public.expect_error($$select public.buy_item('sticker-riak', 50)$$, '42501');
select public.expect_error($$insert into public.class_skips (user_id, class_id) values ('00000000-0000-4000-8000-00000000000a', 'css-basics')$$, '42501');
select public.expect_error($$insert into public.profiles (id) values ('00000000-0000-4000-8000-00000000000a')$$, '42501');
select public.expect_error($$insert into public.lesson_progress values ('00000000-0000-4000-8000-00000000000a', 'a/02', now(), 10)$$, '42501');
select public.expect_error($$select 1 from public.error_reports$$, '42501');
select public.expect_rows($$insert into public.error_reports (lesson_id, exercise_id, reason) values ('a/01', 'q1', 'typo')$$, 1);
select public.expect_error($$insert into public.error_reports (user_id, lesson_id, exercise_id, reason) values ('00000000-0000-4000-8000-00000000000b', 'a/01', 'q1', 'typo')$$, '42501');
select public.expect_error($$insert into public.error_reports (lesson_id, exercise_id, reason) select 'a/01', 'q1', 'typo' from generate_series(1, 200)$$, 'PT429');

reset role;
-- The forum. Five people: A to E. A and C to E report, B writes.
insert into auth.users (id, aud, role, email)
select ('00000000-0000-4000-8000-0000000000' || x)::uuid, 'authenticated', 'authenticated', 'forum-' || x || '@example.com'
from unnest(array['f1', 'f2', 'f3', 'f4', 'f5', 'f6']) x;
create function public.act_as(x text) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', '00000000-0000-4000-8000-0000000000' || x, 'role', 'authenticated')::text, true)
$$;
create function public.expect_value(statement text, expected text) returns void
language plpgsql as $$
declare got text;
begin
  execute statement into got;
  if got is distinct from expected then
    raise exception 'expected %, got % for: %', expected, got, statement;
  end if;
end $$;
grant execute on function public.act_as, public.expect_value to anon, authenticated;

set local role authenticated;
select public.act_as('f1');
-- Nothing before joining, and never the tables themselves.
select public.expect_rows($$select * from public.forum_me()$$, 0);
select public.expect_error($$select * from public.forum_list()$$, 'PT403');
select public.expect_error($$select public.forum_post('chat', 'hai')$$, 'PT403');
select public.expect_error($$select public.forum_report('rude', member => 'x')$$, 'PT403');
select public.expect_error($$select 1 from public.forum_members$$, '42501');
select public.expect_error($$select 1 from public.forum_posts$$, '42501');
select public.expect_error($$select 1 from public.forum_replies$$, '42501');
select public.expect_error($$select 1 from public.forum_reports$$, '42501');
select public.expect_error($$select 1 from public.forum_blocks$$, '42501');
select public.expect_error($$select private.forum_writer()$$, '42501');
select public.expect_error($$select public.forum_join('Orang')$$, '23514');
select public.expect_error($$select public.forum_join('ab')$$, '23514');
select public.expect_error($$select public.forum_join('admin')$$, '23514');
select public.forum_join('orang_a');
select public.forum_join('other_name');
select public.expect_value($$select name from public.forum_me()$$, 'orang_a');
select public.act_as('f2');
select public.expect_error($$select public.forum_join('orang_a')$$, 'PT409');
select public.forum_join('orang_b');
select public.act_as('f3'); select public.forum_join('orang_c');
select public.act_as('f4'); select public.forum_join('orang_d');
select public.act_as('f5'); select public.forum_join('orang_e');

-- B writes. Text is trimmed; empty and long text is refused.
select public.act_as('f2');
select public.forum_post('chat', E'  halo semua \n');
select public.expect_value($$select body from public.forum_list(array['chat']) where author = 'orang_b'$$, 'halo semua');
select public.expect_error($$select public.forum_post('chat', E' \n ')$$, '23514');
select public.expect_error($$select public.forum_post('chat', repeat('x', 501))$$, '23514');
select public.expect_error($$select public.forum_post('chat', 'x', 'html-basics')$$, '23514');
select public.expect_error($$select public.forum_post('question', 'x')$$, '23514');
select public.expect_error($$select public.forum_post('question', 'x', 'html-basics', 'css-basics/01-x')$$, '23514');
select public.expect_error($$select public.forum_post('news', 'x', 'html-basics')$$, '23514');
select public.forum_post('question', 'kenapa?', 'html-basics', 'html-basics/01-what-is-html', 2, '<p>');
-- A project needs the finished lesson.
select public.expect_error($$select public.forum_post('project', 'lihat', 'html-basics', code => '<h1>')$$, 'PT403');
insert into public.lesson_progress values ('00000000-0000-4000-8000-0000000000f2', 'html-basics/project', now(), 10);
select public.expect_error($$select public.forum_post('project', 'lihat', 'html-basics')$$, '23514');
select public.forum_post('project', 'lihat', 'html-basics', code => '<h1>');
-- Three projects and five questions a day, five messages a minute.
select public.forum_post('project', 'lihat', 'html-basics', code => '<h1>') from generate_series(1, 2);
select public.expect_error($$select public.forum_post('project', 'lihat', 'html-basics', code => '<h1>')$$, 'PT429');
select public.forum_post('question', 'lagi?', 'html-basics') from generate_series(1, 4);
select public.expect_error($$select public.forum_post('question', 'lagi?', 'html-basics')$$, 'PT429');
select public.forum_post('chat', 'pesan ' || n) from generate_series(1, 4) n;
select public.expect_error($$select public.forum_post('chat', 'pesan')$$, 'PT429');
select public.expect_error($$select public.forum_reply((select max(id) from public.forum_list(array['question'])), 'x')$$, 'PT429');

-- The shop's stickers and frames only show once bought.
update public.profiles set photo = 'riak', frame = 'garis' where id = '00000000-0000-4000-8000-0000000000f2';
select public.expect_value($$select coalesce(photo, '-') || coalesce(frame, '-') from public.forum_list(array['chat']) where author = 'orang_b' limit 1$$, '--');
update public.profiles set photo = 'firstTile' where id = '00000000-0000-4000-8000-0000000000f2';
select public.expect_value($$select photo from public.forum_list(array['chat']) where author = 'orang_b' limit 1$$, 'firstTile');

-- A replies; B hears of it, marks it, and nobody else can.
select public.act_as('f1');
select set_config('test.post', (select min(id)::text from public.forum_list(array['question']) where author = 'orang_b'), true);
select set_config('test.reply', public.forum_reply(current_setting('test.post')::bigint, 'coba ini')::text, true);
select public.expect_value($$select code from public.forum_list(only_id => current_setting('test.post')::bigint)$$, '<p>');
select public.expect_rows($$select 1 from public.forum_list() where code is not null$$, 0);
select public.expect_error($$select public.forum_reply((select max(id) from public.forum_list(array['chat'])), 'x')$$, 'PT404');
select public.expect_error($$select public.forum_mark(current_setting('test.post')::bigint, current_setting('test.reply')::bigint)$$, 'PT404');
reset role;
update public.forum_replies set created_at = now() + interval '1 second';
update public.forum_posts set created_at = now() - interval '2 minutes';
set local role authenticated;
select public.act_as('f2');
select public.expect_value($$select news::text from public.forum_me()$$, 'true');
select public.forum_mark(current_setting('test.post')::bigint, current_setting('test.reply')::bigint);
select public.expect_value($$select (helpful is not null)::text || replies from public.forum_list(only_id => current_setting('test.post')::bigint)$$, 'true1');
select public.expect_error($$select public.forum_mark(current_setting('test.post')::bigint, public.forum_reply(current_setting('test.post')::bigint, 'aku sendiri'))$$, 'PT404');

-- Nobody deletes for someone else.
select public.forum_delete(reply => current_setting('test.reply')::bigint);
select public.expect_value($$select count(*)::text from public.forum_answers(current_setting('test.post')::bigint) where author = 'orang_a'$$, '1');

-- Three different people hide a text, one person three times does not. The
-- owner shows it again, and a fourth report leaves it so.
select public.expect_error($$select public.forum_report('rude', post => current_setting('test.post')::bigint)$$, 'PT404');
select public.act_as('f1');
select public.expect_error($$select public.forum_report('ugly', post => current_setting('test.post')::bigint)$$, '23514');
select public.expect_error($$select public.forum_report('rude')$$, 'PT404');
select public.forum_report('rude', post => current_setting('test.post')::bigint) from generate_series(1, 3);
select public.act_as('f3'); select public.forum_report('spam', post => current_setting('test.post')::bigint);
select public.expect_rows($$select 1 from public.forum_list(only_id => current_setting('test.post')::bigint)$$, 1);
select public.act_as('f4'); select public.forum_report('spam', post => current_setting('test.post')::bigint);
select public.expect_rows($$select 1 from public.forum_list(only_id => current_setting('test.post')::bigint)$$, 0);
select public.expect_rows($$select 1 from public.forum_answers(current_setting('test.post')::bigint)$$, 0);
select public.expect_error($$select public.forum_reply(current_setting('test.post')::bigint, 'x')$$, 'PT404');
reset role;
update public.forum_posts set hidden = false;
set local role authenticated;
select public.act_as('f5'); select public.forum_report('other', post => current_setting('test.post')::bigint);
select public.expect_rows($$select 1 from public.forum_list(only_id => current_setting('test.post')::bigint)$$, 1);
select public.forum_report('other', member => 'orang_b');
select public.forum_report('other', member => 'orang_b');

-- C blocks B: gone from every list, and B cannot reply to C.
select public.act_as('f3');
select set_config('test.mine', public.forum_post('question', 'dari c', 'css-basics')::text, true);
select public.expect_error($$select public.forum_block('orang_c', true)$$, 'PT404');
select public.forum_block('orang_b', true);
select public.expect_rows($$select 1 from public.forum_list() where author = 'orang_b'$$, 0);
select public.expect_rows($$select 1 from public.forum_blocked()$$, 1);
select public.act_as('f2');
select public.expect_error($$select public.forum_reply(current_setting('test.mine')::bigint, 'x')$$, 'PT404');
select public.act_as('f3');
select public.forum_block('orang_b', false);
select public.expect_value($$select (count(*) > 0)::text from public.forum_list() where author = 'orang_b'$$, 'true');

-- Someone who may not write any more still reads.
reset role;
update public.forum_members set can_write = false where name = 'orang_b';
set local role authenticated;
select public.act_as('f2');
select public.expect_error($$select public.forum_post('chat', 'x')$$, 'PT403');
select public.expect_error($$select public.forum_reply(current_setting('test.mine')::bigint, 'x')$$, 'PT403');
select public.expect_value($$select (count(*) > 0)::text from public.forum_list()$$, 'true');

-- Deleting a question takes its replies; the reports keep the words.
select public.forum_delete(post => current_setting('test.post')::bigint);
reset role;
select public.expect_rows($$select 1 from public.forum_replies where id = current_setting('test.reply')::bigint$$, 0);
select public.expect_rows($$select 1 from public.forum_reports where body = 'kenapa?' and post_id is null$$, 4);
select public.expect_rows($$select 1 from public.forum_reports where body is null$$, 1);
set local role authenticated;

-- Someone's profile: what they reached, not who they are or when they studied.
reset role;
update public.profiles set display_name = 'Nama Asli', role = 'frontend', bio = 'halo', photo = 'riak', stickers = 'htmlClass,riak,week'
where id = '00000000-0000-4000-8000-0000000000f2';
insert into public.rewards (user_id, reward_id, earned_at) values
  ('00000000-0000-4000-8000-0000000000f2', 'html-basics', '2026-03-03T03:00Z'),
  ('00000000-0000-4000-8000-0000000000f2', 'xp-week', now());
-- Day 1, 2 and 3; a box on day 3 saves day 4; 5; 6 breaks; day 9 short of its goal; 10.
insert into public.lesson_activity (user_id, day, lesson_id, goal)
select '00000000-0000-4000-8000-0000000000f2', d::date, 'html-basics/01-what-is-html', g
from (values ('2026-03-01', 1), ('2026-03-02', 1), ('2026-03-03', 1), ('2026-03-05', 1), ('2026-03-09', 2), ('2026-03-10', 1)) v(d, g);
select public.expect_value($$select private.best_streak('00000000-0000-4000-8000-0000000000f2')::text$$, '4');
select public.expect_value($$select private.best_streak('00000000-0000-4000-8000-0000000000f6')::text$$, '0');
set local role authenticated;
select public.act_as('f3');
select public.expect_value($$select concat_ws('|', name, mine, coalesce(photo, '-'), role, bio, stickers, best_streak, boxes) from public.forum_member('orang_b')$$, 'orang_b|f|-|frontend|halo|htmlClass,week|4|{html-basics}');
select public.expect_value($$select (row_to_json(m)::text like '%Asli%' or row_to_json(m)::text like '%@%' or row_to_json(m)::text like '%2026-%')::text from public.forum_member('orang_b') m$$, 'false');
select public.expect_value($$select mine::text from public.forum_member('orang_c')$$, 'true');
select public.expect_rows($$select 1 from public.forum_member('siapa_ya')$$, 0);
-- A private account shows its name and photo, and nothing else.
select public.act_as('f2');
select public.forum_set_private(true);
select public.expect_value($$select is_private::text from public.forum_me()$$, 'true');
select public.act_as('f3');
select public.expect_value($$select is_private::text from public.forum_me()$$, 'false');
select public.expect_value($$select concat_ws('|', name, coalesce(role, '-'), bio, stickers, best_streak, xp, done, boxes, is_private) from public.forum_member('orang_b')$$, 'orang_b|-|||0|0|{}|{}|t');
select public.act_as('f2');
select public.forum_set_private(false);
select public.act_as('f3');
select public.expect_value($$select bio from public.forum_member('orang_b')$$, 'halo');
select public.forum_block('orang_b', true);
select public.expect_rows($$select 1 from public.forum_member('orang_b')$$, 0);
select public.forum_block('orang_b', false);
select public.expect_error($$select private.best_streak('00000000-0000-4000-8000-0000000000f2')$$, '42501');
select public.act_as('f6');
select public.expect_error($$select * from public.forum_member('orang_b')$$, 'PT403');
select public.expect_error($$select public.forum_set_private(true)$$, 'PT403');

-- A question's photo: seen by who sees the question, deleted by its author.
reset role;
update public.forum_posts set created_at = now() - interval '2 days';
set local role authenticated;
select public.act_as('f3');
select set_config('test.photo', gen_random_uuid() || '.jpg', true);
insert into storage.objects (bucket_id, name, owner_id) values ('forum-photos', current_setting('test.photo'), '00000000-0000-4000-8000-0000000000f3');
select public.expect_error($$insert into storage.objects (bucket_id, name, owner_id) values ('forum-photos', 'foto.jpg', '00000000-0000-4000-8000-0000000000f3')$$, '42501');
select public.expect_error($$select public.forum_post('question', 'x', 'css-basics', picture => gen_random_uuid() || '.jpg')$$, 'PT404');
select public.act_as('f4');
select public.expect_rows($$select 1 from storage.objects where name = current_setting('test.photo')$$, 0);
select public.expect_error($$select public.forum_post('question', 'x', 'css-basics', picture => current_setting('test.photo'))$$, 'PT404');
select public.act_as('f3');
select public.expect_error($$select public.forum_post('chat', 'x', picture => current_setting('test.photo'))$$, '23514');
select set_config('test.mine', public.forum_post('question', 'lihat fotonya', 'css-basics', picture => current_setting('test.photo'))::text, true);
select public.act_as('f4');
select public.expect_rows($$select 1 from storage.objects where name = current_setting('test.photo')$$, 1);
select public.expect_value($$select (picture = current_setting('test.photo'))::text from public.forum_list(only_id => current_setting('test.mine')::bigint)$$, 'true');
select public.act_as('f6');
select public.expect_rows($$select 1 from storage.objects where name = current_setting('test.photo')$$, 0);
select public.expect_error($$insert into storage.objects (bucket_id, name, owner_id) values ('forum-photos', gen_random_uuid() || '.jpg', '00000000-0000-4000-8000-0000000000f6')$$, '42501');
reset role;
update public.forum_posts set hidden = true where id = current_setting('test.mine')::bigint;
set local role authenticated;
select public.act_as('f4');
select public.expect_rows($$select 1 from storage.objects where name = current_setting('test.photo')$$, 0);
select public.act_as('f3');
insert into storage.objects (bucket_id, name, owner_id) select 'forum-photos', gen_random_uuid() || '.jpg', '00000000-0000-4000-8000-0000000000f3' from generate_series(1, 9);
select public.expect_error($$insert into storage.objects (bucket_id, name, owner_id) values ('forum-photos', gen_random_uuid() || '.jpg', '00000000-0000-4000-8000-0000000000f3')$$, '42501');

-- Only members hear the "something changed" signal, and nobody can send one.
-- The signal itself is not tested: its table has no partition until a phone has
-- connected to Realtime, and only that service may add one.
select public.expect_value($$select private.forum_is_member()::text$$, 'true');
select public.act_as('f6');
select public.expect_value($$select private.forum_is_member()::text$$, 'false');
reset role;
select public.expect_value($$select string_agg(cmd, ',') from pg_policies where schemaname = 'realtime' and tablename = 'messages'$$, 'SELECT');

set local role anon;
select set_config('request.jwt.claims', '{"role":"anon"}', true);
select public.expect_error($$select * from public.forum_me()$$, '42501');
select public.expect_error($$select * from public.forum_list()$$, '42501');
select public.expect_error($$select public.forum_join('tamu_x')$$, '42501');
select public.expect_error($$select * from public.forum_member('orang_b')$$, '42501');
select public.expect_error($$select public.forum_set_private(true)$$, '42501');
select public.expect_error($$select public.forum_post('chat', 'x')$$, '42501');

rollback;
