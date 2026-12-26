-- The forum. Learners never touch its tables: they read and write through the
-- functions below, which keep to the rules, the blocks and the limits.
create schema private;
revoke all on schema private from public;

create table public.forum_members (
  user_id uuid primary key references public.profiles on delete cascade,
  name text not null unique check (
    name ~ '^[a-z0-9_]{3,20}$'
    and name not in ('admin', 'kodelima', 'moderator', 'support')
  ),
  agreed_at timestamptz not null default now(), -- to the rules, and to being 13
  seen_at timestamptz not null default now(), -- when they last opened the forum
  can_write boolean not null default true -- the owner takes this away
);

create table public.forum_posts (
  id bigint generated always as identity primary key,
  author uuid not null references public.forum_members on delete cascade,
  kind text not null check (kind in ('chat', 'question', 'project')),
  body text not null check (
    body = btrim(body, E' \t\r\n')
    and char_length(body) between 1 and case kind when 'chat' then 500 else 1000 end
  ),
  class_id text check (class_id ~ '^[a-z0-9-]{1,60}$'),
  lesson_id text check (char_length(lesson_id) <= 100 and lesson_id ~ '^[a-z0-9-]+/[a-z0-9-]+$'),
  step int check (step between 1 and 100), -- the step of the lesson, from 1
  code text check (char_length(code) between 1 and 10000),
  helpful bigint, -- the reply that the asker marked
  hidden boolean not null default false,
  created_at timestamptz not null default now(),
  check ((kind = 'chat') = (class_id is null)),
  check (kind = 'question' or (lesson_id is null and step is null)),
  check (step is null or lesson_id is not null),
  check (lesson_id is null or split_part(lesson_id, '/', 1) = class_id),
  check (kind <> 'chat' or code is null),
  check (kind <> 'project' or code is not null)
);
create index forum_posts_author on public.forum_posts (author, created_at);
create index forum_posts_kind on public.forum_posts (kind, id desc);

create table public.forum_replies (
  id bigint generated always as identity primary key,
  post_id bigint not null references public.forum_posts on delete cascade,
  author uuid not null references public.forum_members on delete cascade,
  body text not null check (
    body = btrim(body, E' \t\r\n') and char_length(body) between 1 and 500
  ),
  hidden boolean not null default false,
  created_at timestamptz not null default now()
);
create index forum_replies_post on public.forum_replies (post_id, id);
create index forum_replies_author on public.forum_replies (author, created_at);

alter table public.forum_posts add foreign key (helpful)
  references public.forum_replies on delete set null;
create index forum_posts_helpful on public.forum_posts (helpful) where helpful is not null;

-- What people report. [body] keeps the words, also when the author deletes
-- them. A report without a post or reply is about the person.
create table public.forum_reports (
  id bigint generated always as identity primary key,
  reporter uuid not null references public.forum_members on delete cascade,
  about uuid not null references public.forum_members on delete cascade,
  post_id bigint references public.forum_posts on delete set null,
  reply_id bigint references public.forum_replies on delete set null,
  body text,
  reason text not null check (reason in ('rude', 'unsafe', 'spam', 'private', 'other')),
  created_at timestamptz not null default now(),
  unique (reporter, post_id),
  unique (reporter, reply_id)
);
create unique index forum_reports_person on public.forum_reports (reporter, about) where body is null;
create index forum_reports_about on public.forum_reports (about);
create index forum_reports_post on public.forum_reports (post_id);
create index forum_reports_reply on public.forum_reports (reply_id);

create table public.forum_blocks (
  blocker uuid not null references public.forum_members on delete cascade,
  blocked uuid not null references public.forum_members on delete cascade,
  primary key (blocker, blocked),
  check (blocker <> blocked)
);
create index forum_blocks_blocked on public.forum_blocks (blocked);

alter table public.forum_members enable row level security;
alter table public.forum_posts enable row level security;
alter table public.forum_replies enable row level security;
alter table public.forum_reports enable row level security;
alter table public.forum_blocks enable row level security;
revoke all on public.forum_members, public.forum_posts, public.forum_replies,
  public.forum_reports, public.forum_blocks from public, anon, authenticated;

create function private.forum_is_member() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.forum_members where user_id = (select auth.uid()))
$$;

-- The caller, who has to have joined. PostgREST answers PT403 with HTTP 403.
create function private.forum_reader() returns uuid
language plpgsql stable security definer set search_path = '' as $$
begin
  if not private.forum_is_member() then
    raise sqlstate 'PT403' using message = 'not a member';
  end if;
  return auth.uid();
end $$;

-- The caller, who may write. One message at a time per person, or several sent
-- at once would slip under the limits.
create function private.forum_writer() returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  me constant uuid := private.forum_reader();
begin
  perform 1 from public.forum_members where user_id = me and can_write for no key update;
  if not found then
    raise sqlstate 'PT403' using message = 'may not write';
  end if;
  return me;
end $$;

-- Chat messages and replies count together: 5 a minute.
create function private.forum_limit_messages(me uuid) returns void
language plpgsql stable security definer set search_path = '' as $$
declare
  since constant timestamptz := now() - interval '1 minute';
begin
  if (select count(*) from public.forum_posts
        where author = me and kind = 'chat' and created_at > since)
    + (select count(*) from public.forum_replies
        where author = me and created_at > since) >= 5 then
    raise sqlstate 'PT429' using message = 'too many messages';
  end if;
end $$;

-- A sticker or frame from the shop only shows when it was bought. The other
-- stickers are earned on the phone, so the server cannot check them.
create function private.forum_shown(who uuid, kind text, thing text) returns text
language sql stable security definer set search_path = '' as $$
  select thing where not exists (
    select 1 from public.shop_items i where i.item_id = kind || '-' || thing
      and not exists (select 1 from public.coin_entries c
        where c.user_id = who and c.kind = 'purchase' and c.ref = i.item_id)
  )
$$;

-- What [me] may see.
create function private.forum_hides(me uuid, author uuid, hidden boolean) returns boolean
language sql stable security definer set search_path = '' as $$
  select hidden or exists (select 1 from public.forum_blocks b
    where b.blocker = me and b.blocked = author)
$$;

create function public.forum_me() returns table (name text, can_write boolean, news boolean)
language sql stable security definer set search_path = '' as $$
  select m.name, m.can_write, exists (
    select 1 from public.forum_posts p
    join public.forum_replies r on r.post_id = p.id
    where p.author = m.user_id and r.author <> m.user_id and r.created_at > m.seen_at
      and not p.hidden and not private.forum_hides(m.user_id, r.author, r.hidden)
  )
  from public.forum_members m where m.user_id = (select auth.uid())
$$;

-- Joining says yes to the rules. Joining twice changes nothing.
create function public.forum_join(new_name text) returns void
language plpgsql security definer set search_path = '' as $$
declare
  me constant uuid := auth.uid();
begin
  if me is null then
    raise insufficient_privilege using message = 'no account';
  end if;
  insert into public.profiles (id) values (me) on conflict do nothing;
  if private.forum_is_member() then return; end if;
  insert into public.forum_members (user_id, name) values (me, new_name);
exception when unique_violation then
  raise sqlstate 'PT409' using message = 'name taken';
end $$;

create function public.forum_seen() returns void
language sql security definer set search_path = '' as $$
  update public.forum_members set seen_at = now() where user_id = (select auth.uid())
$$;

-- Thirty posts at a time, newest first, older than [before] when given. Or the
-- one with id [only_id]; the code is left out of a list.
create function public.forum_list(
  kinds text[] default array['chat', 'question', 'project'],
  in_class text default null,
  before bigint default null,
  only_id bigint default null
) returns table (
  id bigint, kind text, author text, photo text, frame text, mine boolean,
  created_at timestamptz, body text, class_id text, lesson_id text, step int,
  code text, helpful bigint, replies int
)
language plpgsql stable security definer set search_path = '' as $$
#variable_conflict use_column
declare
  me constant uuid := private.forum_reader();
begin
  return query
  select p.id, p.kind, m.name,
    private.forum_shown(p.author, 'sticker', f.photo),
    private.forum_shown(p.author, 'frame', f.frame),
    p.author = me, p.created_at, p.body, p.class_id, p.lesson_id, p.step,
    case when only_id is not null then p.code end, p.helpful,
    (select count(*)::int from public.forum_replies r
      where r.post_id = p.id and not private.forum_hides(me, r.author, r.hidden))
  from public.forum_posts p
  join public.forum_members m on m.user_id = p.author
  join public.profiles f on f.id = p.author
  where p.kind = any (kinds)
    and (in_class is null or p.class_id = in_class)
    and (before is null or p.id < before)
    and (only_id is null or p.id = only_id)
    and not private.forum_hides(me, p.author, p.hidden)
  order by p.id desc limit 30;
end $$;

-- The replies to a post, oldest first.
-- shortcut: the first 200, which is enough until posts get that popular.
create function public.forum_answers(post bigint) returns table (
  id bigint, author text, photo text, frame text, mine boolean,
  created_at timestamptz, body text
)
language plpgsql stable security definer set search_path = '' as $$
#variable_conflict use_column
declare
  me constant uuid := private.forum_reader();
begin
  return query
  select r.id, m.name,
    private.forum_shown(r.author, 'sticker', f.photo),
    private.forum_shown(r.author, 'frame', f.frame),
    r.author = me, r.created_at, r.body
  from public.forum_replies r
  join public.forum_posts p on p.id = r.post_id
  join public.forum_members m on m.user_id = r.author
  join public.profiles f on f.id = r.author
  where r.post_id = post
    and not private.forum_hides(me, p.author, p.hidden)
    and not private.forum_hides(me, r.author, r.hidden)
  order by r.id limit 200;
end $$;

create function public.forum_post(
  kind text, body text, class_id text default null, lesson_id text default null,
  step int default null, code text default null
) returns bigint
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
  me constant uuid := private.forum_writer();
  made bigint;
begin
  if kind = 'chat' then
    perform private.forum_limit_messages(me);
  elsif (select count(*) from public.forum_posts p
      where p.author = me and p.kind = forum_post.kind
        and p.created_at > now() - interval '1 day')
      >= (case kind when 'question' then 5 else 3 end) then
    raise sqlstate 'PT429' using message = 'too many posts today';
  end if;
  if kind = 'project' and not exists (select 1 from public.lesson_progress l
      where l.user_id = me and l.lesson_id = class_id || '/project') then
    raise sqlstate 'PT403' using message = 'project not finished';
  end if;
  insert into public.forum_posts (author, kind, body, class_id, lesson_id, step, code)
  values (me, kind, btrim(body, E' \t\r\n'), class_id, lesson_id, step, code)
  returning id into made;
  return made;
end $$;

create function public.forum_reply(post bigint, body text) returns bigint
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
  me constant uuid := private.forum_writer();
  made bigint;
begin
  perform private.forum_limit_messages(me);
  -- Someone who was blocked cannot reply to the one who did that.
  if not exists (select 1 from public.forum_posts p where p.id = post
      and p.kind <> 'chat' and not private.forum_hides(me, p.author, p.hidden)
      and not private.forum_hides(p.author, me, false)) then
    raise sqlstate 'PT404' using message = 'no such post';
  end if;
  insert into public.forum_replies (post_id, author, body)
  values (post, me, btrim(body, E' \t\r\n')) returning id into made;
  return made;
end $$;

-- Marks the reply that helped; null takes the mark away. Only the asker can,
-- and not on their own reply.
create function public.forum_mark(post bigint, reply bigint) returns void
language plpgsql security definer set search_path = '' as $$
declare
  me constant uuid := private.forum_reader();
begin
  update public.forum_posts p set helpful = reply
  where p.id = post and p.author = me and p.kind = 'question'
    and (reply is null or exists (select 1 from public.forum_replies r
      where r.id = reply and r.post_id = post and r.author <> me));
  if not found then
    raise sqlstate 'PT404' using message = 'nothing to mark';
  end if;
end $$;

-- Deletes the caller's own post, with its replies, or their own reply. What is
-- already gone is fine, so a lost answer can be retried.
create function public.forum_delete(post bigint default null, reply bigint default null)
returns void language sql security definer set search_path = '' as $$
  delete from public.forum_posts where id = post and author = (select auth.uid());
  delete from public.forum_replies where id = reply and author = (select auth.uid());
$$;

-- Reports a post, a reply, or the person called [member]. The same report again
-- changes nothing. The third person to report a text hides it until the owner
-- has looked; once shown again, a fourth does not hide it.
create function public.forum_report(
  reason text, post bigint default null, reply bigint default null, member text default null
) returns void
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
  me constant uuid := private.forum_reader();
  who uuid;
  words text;
begin
  if num_nonnulls(post, reply, member) <> 1 then
    raise sqlstate 'PT404' using message = 'report one thing';
  end if;
  perform 1 from public.forum_members where user_id = me for no key update;
  if (select count(*) from public.forum_reports r
      where r.reporter = me and r.created_at > now() - interval '1 day') >= 20 then
    raise sqlstate 'PT429' using message = 'too many reports today';
  end if;
  -- Locked, so that two reports at once are not both the second.
  if post is not null then
    select p.author, p.body into who, words from public.forum_posts p
    where p.id = post for no key update;
  elsif reply is not null then
    select r.author, r.body into who, words from public.forum_replies r
    where r.id = reply for no key update;
  else
    select m.user_id into who from public.forum_members m where m.name = member;
  end if;
  if who is null or who = me then
    raise sqlstate 'PT404' using message = 'nothing to report';
  end if;
  insert into public.forum_reports (reporter, about, post_id, reply_id, body, reason)
  values (me, who, post, reply, words, reason) on conflict do nothing;
  if not found then return; end if;
  if (select count(*) from public.forum_reports r where r.post_id = post) = 3 then
    update public.forum_posts p set hidden = true where p.id = post;
  end if;
  if (select count(*) from public.forum_reports r where r.reply_id = reply) = 3 then
    update public.forum_replies r set hidden = true where r.id = reply;
  end if;
end $$;

create function public.forum_block(member text, blocked boolean) returns void
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
  me constant uuid := private.forum_reader();
  who uuid;
begin
  select m.user_id into who from public.forum_members m where m.name = member;
  if who is null or who = me then
    raise sqlstate 'PT404' using message = 'nobody to block';
  end if;
  if blocked then
    insert into public.forum_blocks (blocker, blocked) values (me, who) on conflict do nothing;
  else
    delete from public.forum_blocks b where b.blocker = me and b.blocked = who;
  end if;
end $$;

-- The names of the people the caller blocked, to let them back in.
create function public.forum_blocked() returns setof text
language sql stable security definer set search_path = '' as $$
  select m.name from public.forum_blocks b
  join public.forum_members m on m.user_id = b.blocked
  where b.blocker = (select auth.uid()) order by m.name
$$;

-- Tells open forums that something changed, never what: they ask again, and get
-- only what they may see.
create function private.forum_changed() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  perform realtime.send('{}'::jsonb, 'changed', 'forum', true);
  return null;
end $$;
create trigger forum_changed after insert or update or delete on public.forum_posts
  for each statement execute function private.forum_changed();
create trigger forum_changed after insert or update or delete on public.forum_replies
  for each statement execute function private.forum_changed();

create policy "Forum members hear that something changed" on realtime.messages
  for select to authenticated
  using (extension = 'broadcast' and (select realtime.topic()) = 'forum'
    and (select private.forum_is_member()));

revoke execute on all functions in schema private from public, anon, authenticated;
grant usage on schema private to authenticated;
grant execute on function private.forum_is_member to authenticated;

revoke execute on function public.forum_me, public.forum_join, public.forum_seen,
  public.forum_list, public.forum_answers, public.forum_post, public.forum_reply,
  public.forum_mark, public.forum_delete, public.forum_report, public.forum_block,
  public.forum_blocked from public, anon, authenticated;
grant execute on function public.forum_me, public.forum_join, public.forum_seen,
  public.forum_list, public.forum_answers, public.forum_post, public.forum_reply,
  public.forum_mark, public.forum_delete, public.forum_report, public.forum_block,
  public.forum_blocked to authenticated;
