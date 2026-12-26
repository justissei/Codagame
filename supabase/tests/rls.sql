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
select public.expect_error($$insert into public.class_skips (user_id, class_id) values ('00000000-0000-4000-8000-00000000000a', 'css-basics')$$, '42501');
select public.expect_error($$insert into public.profiles (id) values ('00000000-0000-4000-8000-00000000000a')$$, '42501');
select public.expect_error($$insert into public.lesson_progress values ('00000000-0000-4000-8000-00000000000a', 'a/02', now(), 10)$$, '42501');
select public.expect_error($$select 1 from public.error_reports$$, '42501');
select public.expect_rows($$insert into public.error_reports (lesson_id, exercise_id, reason) values ('a/01', 'q1', 'typo')$$, 1);
select public.expect_error($$insert into public.error_reports (user_id, lesson_id, exercise_id, reason) values ('00000000-0000-4000-8000-00000000000b', 'a/01', 'q1', 'typo')$$, '42501');
select public.expect_error($$insert into public.error_reports (lesson_id, exercise_id, reason) select 'a/01', 'q1', 'typo' from generate_series(1, 200)$$, 'PT429');

rollback;
