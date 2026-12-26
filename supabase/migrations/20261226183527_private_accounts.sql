-- A private account: the others see only the name and photo that also stand
-- beside its posts. The server holds the rest back.
alter table public.forum_members add column is_private boolean not null default false;

create function public.forum_set_private(is_on boolean) returns void
language plpgsql security definer set search_path = '' as $$
declare
  me constant uuid := private.forum_reader();
begin
  update public.forum_members set is_private = is_on where user_id = me;
end $$;

-- As before, with the choice at the end.
drop function public.forum_me();
create function public.forum_me() returns table (
  name text, can_write boolean, news boolean, is_private boolean
)
language sql stable security definer set search_path = '' as $$
  select m.name, m.can_write, exists (
    select 1 from public.forum_posts p
    join public.forum_replies r on r.post_id = p.id
    where p.author = m.user_id and r.author <> m.user_id and r.created_at > m.seen_at
      and not p.hidden and not private.forum_hides(m.user_id, r.author, r.hidden)
  ), m.is_private
  from public.forum_members m where m.user_id = (select auth.uid())
$$;

-- As before, but a private account comes with nothing in it, to its owner too:
-- that page shows what the others see.
drop function public.forum_member(text);
create function public.forum_member(member text) returns table (
  name text, mine boolean, photo text, frame text, role text, bio text,
  stickers text, best_streak int, xp int, done text[], boxes text[], is_private boolean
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
    case when not m.is_private then f.role end,
    case when m.is_private then '' else f.bio end,
    case when m.is_private then '' else
      coalesce((select string_agg(s.name, ',' order by s.place)
        from unnest(string_to_array(f.stickers, ',')) with ordinality s(name, place)
        where private.forum_shown(m.user_id, 'sticker', s.name) is not null), '') end,
    case when m.is_private then 0 else private.best_streak(m.user_id) end,
    case when m.is_private then 0 else
      coalesce((select sum(l.xp)::int from public.lesson_progress l where l.user_id = m.user_id), 0) end,
    array(select l.lesson_id from public.lesson_progress l
      where l.user_id = m.user_id and not m.is_private order by 1),
    array(select r.reward_id from public.rewards r
      where r.user_id = m.user_id and r.reward_id not like 'xp-%' and not m.is_private order by 1),
    m.is_private
  from public.forum_members m
  join public.profiles f on f.id = m.user_id
  where m.name = member and not private.forum_hides(me, m.user_id, false);
end $$;

revoke execute on function public.forum_set_private, public.forum_me, public.forum_member
  from public, anon, authenticated;
grant execute on function public.forum_set_private, public.forum_me, public.forum_member
  to authenticated;
