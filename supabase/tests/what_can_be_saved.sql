begin;
\ir support/helpers.sql

insert into auth.users (id, aud, role, email, email_confirmed_at) values
  ('00000000-0000-0000-0000-0000000010a1', 'authenticated', 'authenticated', 'tam@test.dev', now()),
  ('00000000-0000-0000-0000-0000000010a2', 'authenticated', 'authenticated', 'mod@test.dev', now());
insert into public.users (id, email, username, auth_user_id) values
  ('00000000-0000-0000-0000-0000000010b1', 'tam@test.dev', 'tam', '00000000-0000-0000-0000-0000000010a1'),
  ('00000000-0000-0000-0000-0000000010b2', 'mod@test.dev', 'modder', '00000000-0000-0000-0000-0000000010a2');
insert into public.moderators (user_id) values ('00000000-0000-0000-0000-0000000010b2');
insert into public.episode_watched (user_id, show_id, show_name, season_number, episode_number)
  values ('00000000-0000-0000-0000-0000000010b1', 9, 'Nine', 1, 6);

-- Season numbering is everyone's, so a member's is passed over without an error, and a moderator's is taken.
create or replace function pg_temp.split_as(auth_id text) returns int language sql as $$
  select pg_temp.count_as(auth_id, $q$select count(*) from (select public.record_season_splits(9, '[{"tmdb_season": 1, "part_sizes": [5, 5]}]')) x$q$)
$$;
select pg_temp.split_as('00000000-0000-0000-0000-0000000010a1');
select pg_temp.expect('a member can''t renumber everyone''s seasons', (select count(*)::int from public.season_splits where show_id = 9), 0);
select pg_temp.split_as('00000000-0000-0000-0000-0000000010a2');
select pg_temp.expect('a moderator can',
  (select season_number || '-' || episode_number from public.episode_watched where show_id = 9), '2-1');

create or replace function pg_temp.push_to(address text) returns int language sql as $$
  select pg_temp.count_as('00000000-0000-0000-0000-0000000010a1',
    format('select count(*) from (select public.register_push_subscription(%L, %L, %L)) x', address, 'key', 'auth'))
$$;
create or replace function pg_temp.push_refused(address text) returns boolean language plpgsql as $$
begin
  perform pg_temp.push_to(address);
  return false;
exception when check_violation then return true;
end $$;
select pg_temp.expect('browsers'' own push services are taken',
  (select bool_or(pg_temp.push_refused(address)) from unnest(array[
    'https://web.push.apple.com/a', 'https://fcm.googleapis.com/fcm/send/a',
    'https://updates.push.services.mozilla.com/wpush/v2/a', 'https://wns2-by3p.notify.windows.com/w/?token=a']) address), false);
reset role;
select pg_temp.expect('any other address is refused',
  (select bool_and(pg_temp.push_refused(address)) from unnest(array[
    'http://web.push.apple.com/a', 'https://evil.test/a', 'https://evilpush.apple.com.evil.test/a', 'https://xpush.apple.com/a',
    'https://169.254.169.254/latest', 'https://evil.test/push.apple.com/', 'https://user@evil.test#push.apple.com/']) address), true);
reset role;

select pg_temp.expect('a username keeps its shape', pg_temp.rows_as('00000000-0000-0000-0000-0000000010a1',
  $q$update public.users set username = 'not a name' where username = 'tam'$q$), -1);
select pg_temp.expect('a name has an end', pg_temp.rows_as('00000000-0000-0000-0000-0000000010a1',
  $q$update public.users set first_name = repeat('a', 101) where username = 'tam'$q$), -1);
select pg_temp.expect('a list''s name has an end', pg_temp.rows_as('00000000-0000-0000-0000-0000000010a1',
  $q$insert into public.show_lists (user_id, name) values ('00000000-0000-0000-0000-0000000010b1', repeat('a', 201))$q$), -1);
select pg_temp.expect('a poster is a TMDB path, not an address', pg_temp.rows_as('00000000-0000-0000-0000-0000000010a1',
  $q$insert into public.watchlist (user_id, show_id, show_name, show_poster_path)
     values ('00000000-0000-0000-0000-0000000010b1', 1, 'One', '//evil.test/track.png')$q$), -1);
select pg_temp.expect('a real poster is saved', pg_temp.rows_as('00000000-0000-0000-0000-0000000010a1',
  $q$insert into public.watchlist (user_id, show_id, show_name, show_poster_path)
     values ('00000000-0000-0000-0000-0000000010b1', 1, 'One', '/abc_D-1.jpg')$q$), 1);
select pg_temp.expect('when an account was made can''t be changed', pg_temp.rows_as('00000000-0000-0000-0000-0000000010a1',
  $q$update public.users set created_at = now() where username = 'tam'$q$), -1);

-- Nothing in the public schema can be emptied or hooked by a member, server-only tables aren't granted, and new things start closed.
select pg_temp.expect('no table can be emptied through the API', (
  select count(*)::int from pg_class where relnamespace = 'public'::regnamespace and relkind in ('r', 'v', 'p')
    and (has_table_privilege('authenticated', oid, 'truncate, trigger, references') or has_table_privilege('anon', oid, 'truncate, trigger, references'))), 0);
select pg_temp.expect('passkeys are the server''s alone', (
  select count(*)::int from unnest(array['webauthn_credentials', 'webauthn_challenges']) name
  where has_table_privilege('authenticated', 'public.' || name, 'select, insert, update, delete')
    or has_table_privilege('anon', 'public.' || name, 'select, insert, update, delete')), 0);
select pg_temp.expect('nobody signed out can call a function', (
  select count(*)::int from pg_proc where pronamespace = 'public'::regnamespace and has_function_privilege('anon', oid, 'execute')), 0);
create table public.made_later (id integer);
create function public.made_later_too() returns integer language sql as 'select 1';
select pg_temp.expect('a new table starts closed', has_table_privilege('authenticated', 'public.made_later', 'select, insert'), false);
select pg_temp.expect('and a new function', has_function_privilege('authenticated', 'public.made_later_too()', 'execute'), false);

rollback;
