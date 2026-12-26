-- What a learner shows on their profile: the direction they picked, a line about
-- themselves and up to four stickers by their names in the app, with commas.
alter table public.profiles
  add column role text
    check (role in ('frontend', 'backend', 'fullstack', 'design', 'exploring')),
  add column bio text not null default ''
    check (char_length(bio) <= 150),
  add column stickers text not null default ''
    check (char_length(stickers) <= 120 and stickers ~ '^([A-Za-z0-9]+(,[A-Za-z0-9]+){0,3})?$');

grant update (role, bio, stickers) on public.profiles to authenticated;
