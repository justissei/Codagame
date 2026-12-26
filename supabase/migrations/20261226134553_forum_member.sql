-- What forum members see of each other: never the email, the name from
-- Pengaturan, or on which days someone studied.

-- The longest streak, by the rules of lib/logic/streak.dart, which has to stay
-- the same. Days before the app existed are left out, so that the walk is short.
create function private.best_streak(who uuid) returns int
language plpgsql stable security definer set search_path = '' as $$
declare
  best int := 0; days int := 0; freezes int := 0; towards int := 0; from_boxes int := 0;
  d record;
begin
  for d in
    with studied as (
      select a.day, count(*) >= min(a.goal) as met from public.lesson_activity a
      where a.user_id = who and a.day between date '2026-01-01' and current_date + 1
      group by a.day
    ), boxes as (
      -- shortcut: Jakarta's date for everyone, until people elsewhere use it.
      select (r.earned_at at time zone 'Asia/Jakarta')::date as day from public.rewards r
      where r.user_id = who and r.reward_id not like 'xp-%'
    )
    select coalesce(s.met, false) as met,
      (select count(*) from boxes b where b.day <= g.day::date) as opened
    from generate_series((select min(day) from studied), (select max(day) from studied), interval '1 day') g(day)
    left join studied s on s.day = g.day::date
    order by g.day
  loop
    if d.met then
      days := days + 1;
      best := greatest(best, days);
      towards := towards + 1;
      if towards = 7 then
        towards := 0;
        freezes := least(freezes + 1, 2);
      end if;
    elsif days > 0 then
      while freezes < 2 and from_boxes < d.opened loop
        freezes := freezes + 1;
        from_boxes := from_boxes + 1;
      end loop;
      if freezes > 0 then freezes := freezes - 1; else days := 0; end if;
    end if;
    while freezes < 2 and from_boxes < d.opened loop
      freezes := freezes + 1;
      from_boxes := from_boxes + 1;
    end loop;
  end loop;
  return best;
end $$;

-- The profile of the member called [member]; no row when there is none, or when
-- the caller blocked them. Stickers from the shop only when they were bought.
create function public.forum_member(member text) returns table (
  name text, mine boolean, photo text, frame text, role text, bio text,
  stickers text, best_streak int, xp int, done text[], boxes text[]
)
language plpgsql stable security definer set search_path = '' as $$
#variable_conflict use_column
declare
  me constant uuid := private.forum_reader();
begin
  return query
  select m.name, m.user_id = me,
    private.forum_shown(m.user_id, 'sticker', f.photo),
    private.forum_shown(m.user_id, 'frame', f.frame),
    f.role, f.bio,
    coalesce((select string_agg(s.name, ',' order by s.place)
      from unnest(string_to_array(f.stickers, ',')) with ordinality s(name, place)
      where private.forum_shown(m.user_id, 'sticker', s.name) is not null), ''),
    private.best_streak(m.user_id),
    coalesce((select sum(l.xp)::int from public.lesson_progress l where l.user_id = m.user_id), 0),
    array(select l.lesson_id from public.lesson_progress l where l.user_id = m.user_id order by 1),
    array(select r.reward_id from public.rewards r
      where r.user_id = m.user_id and r.reward_id not like 'xp-%' order by 1)
  from public.forum_members m
  join public.profiles f on f.id = m.user_id
  where m.name = member and not private.forum_hides(me, m.user_id, false);
end $$;

revoke execute on function private.best_streak, public.forum_member from public, anon, authenticated;
grant execute on function public.forum_member to authenticated;
