-- The card anyone may see carries someone's first name; a display name is what Home greets them by, never shown to anyone else.
create or replace function private.card_of(u public.users)
returns public.member_card
language sql
immutable
set search_path = ''
as $$
  select row(u.id, u.username, nullif(btrim(u.first_name), ''), u.avatar_path)::public.member_card
$$;
