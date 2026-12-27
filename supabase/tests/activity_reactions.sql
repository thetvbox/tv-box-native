begin;
\ir support/helpers.sql

-- Ann reacts to Ben's finish; Cal can't react for her, Ben's block hides her reactions, and strange emoji are refused.
select set_config('request.jwt.claims', '{}', true);

insert into auth.users (id, aud, role, email, email_confirmed_at) values
  ('00000000-0000-0000-0000-0000000009a1', 'authenticated', 'authenticated', 'ann@react.dev', now()),
  ('00000000-0000-0000-0000-0000000009a2', 'authenticated', 'authenticated', 'ben@react.dev', now()),
  ('00000000-0000-0000-0000-0000000009a3', 'authenticated', 'authenticated', 'cal@react.dev', now());
insert into public.users (id, email, username) values
  ('00000000-0000-0000-0000-0000000009b1', 'ann@react.dev', 'ann'),
  ('00000000-0000-0000-0000-0000000009b2', 'ben@react.dev', 'ben'),
  ('00000000-0000-0000-0000-0000000009b3', 'cal@react.dev', 'cal');
update public.users set is_open = true where id::text like '%09b_';
insert into public.user_auth_links (auth_user_id, user_id, provider) values
  ('00000000-0000-0000-0000-0000000009a1', '00000000-0000-0000-0000-0000000009b1', 'passkey'),
  ('00000000-0000-0000-0000-0000000009a2', '00000000-0000-0000-0000-0000000009b2', 'passkey'),
  ('00000000-0000-0000-0000-0000000009a3', '00000000-0000-0000-0000-0000000009b3', 'passkey');

select pg_temp.expect('a member reacts to a friend''s finish',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000009a1', $q$insert into public.activity_reactions (event_user_id, event_key, user_id, emoji)
    values ('00000000-0000-0000-0000-0000000009b2', 'show-1', '00000000-0000-0000-0000-0000000009b1', '🔥')$q$), 1);
select pg_temp.expect('changing the reaction replaces it',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000009a1', $q$insert into public.activity_reactions (event_user_id, event_key, user_id, emoji)
    values ('00000000-0000-0000-0000-0000000009b2', 'show-1', '00000000-0000-0000-0000-0000000009b1', '❤️')
    on conflict (event_user_id, event_key, user_id) do update set emoji = excluded.emoji$q$), 1);
select pg_temp.expect('the friend sees the reaction',
  pg_temp.count_as('00000000-0000-0000-0000-0000000009a2', $q$select count(*) from public.activity_reactions where emoji = '❤️'$q$), 1);
select pg_temp.expect('no one reacts for someone else',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000009a3', $q$insert into public.activity_reactions (event_user_id, event_key, user_id, emoji)
    values ('00000000-0000-0000-0000-0000000009b2', 'show-1-season-2', '00000000-0000-0000-0000-0000000009b1', '👏')$q$), -1);
select pg_temp.expect('only the six reactions are allowed',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000009a3', $q$insert into public.activity_reactions (event_user_id, event_key, user_id, emoji)
    values ('00000000-0000-0000-0000-0000000009b2', 'show-1', '00000000-0000-0000-0000-0000000009b3', '💩')$q$), -1);
select pg_temp.expect('no one takes back someone else''s reaction',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000009a3', 'delete from public.activity_reactions'), 0);

insert into public.blocks (blocker_id, blocked_id) values ('00000000-0000-0000-0000-0000000009b2', '00000000-0000-0000-0000-0000000009b1');
select pg_temp.expect('a block hides the blocked member''s reactions',
  pg_temp.count_as('00000000-0000-0000-0000-0000000009a2', 'select count(*) from public.activity_reactions'), 0);
select pg_temp.expect('a blocked member cannot react to the blocker',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000009a1', $q$insert into public.activity_reactions (event_user_id, event_key, user_id, emoji)
    values ('00000000-0000-0000-0000-0000000009b2', 'show-2', '00000000-0000-0000-0000-0000000009b1', '😂')$q$), -1);
select pg_temp.expect('a blocked member still reacts to anyone else',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000009a1', $q$insert into public.activity_reactions (event_user_id, event_key, user_id, emoji)
    values ('00000000-0000-0000-0000-0000000009b3', 'show-2', '00000000-0000-0000-0000-0000000009b1', '😂')$q$), 1);
select pg_temp.expect('that reaction cannot be moved onto the blocker',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000009a1', $q$update public.activity_reactions
    set event_user_id = '00000000-0000-0000-0000-0000000009b2' where event_key = 'show-2'$q$), -1);
select pg_temp.expect('a member takes back their own reactions',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000009a1', 'delete from public.activity_reactions'), 2);

do $$
begin
  if not exists (
    select 1 from pg_publication_tables where pubname = 'supabase_realtime' and tablename = 'activity_reactions'
  ) then
    raise exception 'FAIL reactions are not published to Realtime';
  end if;
  raise notice 'PASS reactions stream live';
end $$;

rollback;
