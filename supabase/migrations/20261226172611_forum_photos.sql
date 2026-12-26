-- One photo with a question. The files are in a private bucket: whoever may
-- see the question may see its photo, and nobody else.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('forum-photos', 'forum-photos', false, 250000, array['image/jpeg']);

alter table public.forum_posts
  add column picture text unique check (picture ~ '^[0-9a-f-]{36}\.jpg$'), -- the file's name
  add check (kind = 'question' or picture is null);

-- A member who may write, at most 10 a day, and never in the place of a photo
-- that a question had.
create function private.forum_may_upload(file text) returns boolean
language sql stable security definer set search_path = '' as $$
  select file ~ '^[0-9a-f-]{36}\.jpg$'
    and exists (select 1 from public.forum_members m
      where m.user_id = (select auth.uid()) and m.can_write)
    and not exists (select 1 from public.forum_posts p where p.picture = file)
    and (select count(*) from storage.objects o
      where o.bucket_id = 'forum-photos' and o.owner_id = (select auth.uid())::text
        and o.created_at > now() - interval '1 day') < 10
$$;

create function private.forum_sees_photo(file text) returns boolean
language sql stable security definer set search_path = '' as $$
  select private.forum_is_member() and exists (select 1 from public.forum_posts p
    where p.picture = file and not private.forum_hides((select auth.uid()), p.author, p.hidden))
$$;

create policy "Forum members add photos" on storage.objects for insert to authenticated
  with check (bucket_id = 'forum-photos' and private.forum_may_upload(name));
create policy "Forum members see the photos of questions they see" on storage.objects
  for select to authenticated
  using (bucket_id = 'forum-photos'
    and (owner_id = (select auth.uid())::text or private.forum_sees_photo(name)));
create policy "Forum members delete their own photos" on storage.objects for delete to authenticated
  using (bucket_id = 'forum-photos' and owner_id = (select auth.uid())::text);

-- As before, with the photo. Apps that do not send one keep working.
drop function public.forum_post(text, text, text, text, int, text);
create function public.forum_post(
  kind text, body text, class_id text default null, lesson_id text default null,
  step int default null, code text default null, picture text default null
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
  if picture is not null and not exists (select 1 from storage.objects o
      where o.bucket_id = 'forum-photos' and o.name = picture and o.owner_id = me::text) then
    raise sqlstate 'PT404' using message = 'no such photo';
  end if;
  insert into public.forum_posts (author, kind, body, class_id, lesson_id, step, code, picture)
  values (me, kind, btrim(body, E' \t\r\n'), class_id, lesson_id, step, code, picture)
  returning id into made;
  return made;
end $$;

drop function public.forum_list(text[], text, bigint, bigint);
create function public.forum_list(
  kinds text[] default array['chat', 'question', 'project'],
  in_class text default null,
  before bigint default null,
  only_id bigint default null
) returns table (
  id bigint, kind text, author text, photo text, frame text, mine boolean,
  created_at timestamptz, body text, class_id text, lesson_id text, step int,
  code text, helpful bigint, replies int, picture text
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
      where r.post_id = p.id and not private.forum_hides(me, r.author, r.hidden)),
    p.picture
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

revoke execute on function private.forum_may_upload, private.forum_sees_photo,
  public.forum_post, public.forum_list from public, anon, authenticated;
grant execute on function private.forum_may_upload, private.forum_sees_photo,
  public.forum_post, public.forum_list to authenticated;
