begin;
\ir support/helpers.sql

insert into auth.users (id, aud, role, email, email_confirmed_at) values
  ('00000000-0000-0000-0000-0000000009a1', 'authenticated', 'authenticated', 'rex@test.dev', now()),
  ('00000000-0000-0000-0000-0000000009a2', 'authenticated', 'authenticated', 'sky@test.dev', now());
insert into public.users (id, email, username, auth_user_id) values
  ('00000000-0000-0000-0000-0000000009b1', 'rex@test.dev', 'rex', '00000000-0000-0000-0000-0000000009a1'),
  ('00000000-0000-0000-0000-0000000009b2', 'sky@test.dev', 'sky', '00000000-0000-0000-0000-0000000009a2');

update public.users set is_open = true where id = '00000000-0000-0000-0000-0000000009b2';

create or replace function pg_temp.try_as(auth_id text, statement text) returns text language plpgsql as $$
declare outcome text := 'done';
begin
  perform set_config('request.jwt.claims', '{"sub":"' || auth_id || '","role":"authenticated"}', true);
  set local role authenticated;
  begin
    execute statement;
  exception when others then outcome := sqlstate;
  end;
  reset role;
  return outcome;
end $$;

-- Lists stand in for every table with a daily limit: a hundred fit in a day, one more doesn't, and nobody else is held up.
select pg_temp.expect('a day''s lists fit', pg_temp.try_as('00000000-0000-0000-0000-0000000009a1',
  $q$insert into public.show_lists (user_id, name) select '00000000-0000-0000-0000-0000000009b1', 'List ' || n from generate_series(1, 100) n$q$), 'done');
select pg_temp.expect('one more is too many', pg_temp.try_as('00000000-0000-0000-0000-0000000009a1',
  $q$insert into public.show_lists (user_id, name) values ('00000000-0000-0000-0000-0000000009b1', 'One more')$q$), '53400');
select pg_temp.expect('another member still can', pg_temp.try_as('00000000-0000-0000-0000-0000000009a2',
  $q$insert into public.show_lists (user_id, name) values ('00000000-0000-0000-0000-0000000009b2', 'Mine')$q$), 'done');
update private.attempts set day = day - 1;
select pg_temp.expect('the next day starts afresh', pg_temp.try_as('00000000-0000-0000-0000-0000000009a1',
  $q$insert into public.show_lists (user_id, name) values ('00000000-0000-0000-0000-0000000009b1', 'Tomorrow')$q$), 'done');

select pg_temp.expect('a big import fits', pg_temp.try_as('00000000-0000-0000-0000-0000000009a1',
  $q$insert into public.episode_watched (user_id, show_id, show_name, season_number, episode_number)
     select '00000000-0000-0000-0000-0000000009b1', 1, 'Long One', n / 100, n % 100 from generate_series(1, 12000) n$q$), 'done');

-- Following, unfollowing, and following again tells the other member once, even after they clear it.
create or replace function pg_temp.follow_again() returns void language plpgsql as $$
begin
  perform pg_temp.try_as('00000000-0000-0000-0000-0000000009a1', $q$delete from public.follows where follower_id = '00000000-0000-0000-0000-0000000009b1'$q$);
  perform pg_temp.try_as('00000000-0000-0000-0000-0000000009a1',
    $q$insert into public.follows (follower_id, followed_id) values ('00000000-0000-0000-0000-0000000009b1', '00000000-0000-0000-0000-0000000009b2')$q$);
end $$;
select pg_temp.follow_again() from generate_series(1, 3);
select pg_temp.expect('following three times tells them once',
  (select count(*)::int from public.notifications where user_id = '00000000-0000-0000-0000-0000000009b2' and type = 'follow'), 1);
delete from public.notifications;
select pg_temp.follow_again();
select pg_temp.expect('clearing it doesn''t bring it back', (select count(*)::int from public.notifications where type = 'follow'), 0);

-- Rating one show over and over tells followers once.
insert into public.follows (follower_id, followed_id) values ('00000000-0000-0000-0000-0000000009b2', '00000000-0000-0000-0000-0000000009b1');
delete from public.notifications;
create or replace function pg_temp.rate_again() returns void language plpgsql as $$
begin
  delete from public.show_ratings where user_id = '00000000-0000-0000-0000-0000000009b1' and show_id = 5;
  insert into public.show_ratings (user_id, show_id, show_name, rating) values ('00000000-0000-0000-0000-0000000009b1', 5, 'Five', 4);
end $$;
select pg_temp.rate_again() from generate_series(1, 3);
select pg_temp.expect('rating a show three times tells followers once', (select count(*)::int from public.notifications where type = 'show_rated'), 1);
insert into public.show_ratings (user_id, show_id, show_name, rating)
  select '00000000-0000-0000-0000-0000000009b1', 100 + n, 'Show', 4 from generate_series(1, 200) n;
select pg_temp.expect('and a day''s notices have an end', (select count(*)::int from public.notifications where type = 'show_rated'), 60);
delete from public.notifications;
update private.attempts set day = day - 1;
insert into public.episode_watched (user_id, show_id, show_name, season_number, episode_number, show_total_episodes)
  values ('00000000-0000-0000-0000-0000000009b1', 7, 'Short', 1, 1, 1);
delete from public.notifications;
delete from public.episode_watched where show_id = 7;
insert into public.episode_watched (user_id, show_id, show_name, season_number, episode_number, show_total_episodes)
  values ('00000000-0000-0000-0000-0000000009b1', 7, 'Short', 1, 1, 1);
select pg_temp.expect('finishing a show again the same day tells nobody again', (select count(*)::int from public.notifications), 0);

-- The counts themselves are the server's alone.
select pg_temp.expect('a member can''t see the counts',
  pg_temp.count_as('00000000-0000-0000-0000-0000000009a1', 'select count(*) from private.attempts'), -1);
select pg_temp.expect('or spend anyone''s', pg_temp.count_as('00000000-0000-0000-0000-0000000009a1',
  $q$select count(public.spend_attempt('show_lists-insert', '00000000-0000-0000-0000-0000000009b2', 1))$q$), -1);

-- Twenty pictures at most in a member's own folder.
select pg_temp.expect('pictures up to the most allowed', pg_temp.try_as('00000000-0000-0000-0000-0000000009a1',
  $q$insert into storage.objects (bucket_id, name) values ('avatars', '00000000-0000-0000-0000-0000000009b1/first.jpg')$q$), 'done');
insert into storage.objects (bucket_id, name) select 'avatars', '00000000-0000-0000-0000-0000000009b1/' || n || '.jpg' from generate_series(1, 19) n;
select pg_temp.expect('but no more', pg_temp.try_as('00000000-0000-0000-0000-0000000009a1',
  $q$insert into storage.objects (bucket_id, name) values ('avatars', '00000000-0000-0000-0000-0000000009b1/more.jpg')$q$), '42501');

rollback;
