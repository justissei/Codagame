-- The sticker used as profile photo, by its name in the app; null for none.
alter table public.profiles add column photo text
  check (char_length(photo) <= 50 and photo ~ '^[A-Za-z0-9]+$');

grant update (photo) on public.profiles to authenticated;
