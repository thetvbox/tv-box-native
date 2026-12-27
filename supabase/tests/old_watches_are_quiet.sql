begin;
\ir support/helpers.sql

-- Ivy, whom Jon follows, says where she is in a long show, then finishes one long ago and another today.
insert into public.users (id, email, username) values
  ('00000000-0000-0000-0000-0000000008b1', 'ivy@quiet.dev', 'quiet_ivy'), ('00000000-0000-0000-0000-0000000008b2', 'jon@quiet.dev', 'quiet_jon');
insert into public.follows (follower_id, followed_id) values ('00000000-0000-0000-0000-0000000008b2', '00000000-0000-0000-0000-0000000008b1');
delete from public.notifications;
create or replace function pg_temp.watch(show int, total int, first int, last int, unknown boolean) returns void language sql as $$
  insert into public.episode_watched (user_id, show_id, show_name, show_total_episodes, season_number, episode_number, watched_at, watched_at_unknown)
  select '00000000-0000-0000-0000-0000000008b1', show, 'Show ' || show, total, 1, n, now(), unknown from generate_series(first, last) n
$$;
create or replace function pg_temp.notices() returns int language sql as $$ select count(*)::int from public.notifications where type = 'show_finished' $$;

select pg_temp.watch(8101, 50, 1, 42, true);
select pg_temp.expect('skipping to episode 43 tells nobody', pg_temp.notices(), 0);
select pg_temp.watch(8101, 50, 43, 50, true);
select pg_temp.expect('nor does having seen all of it some time ago', pg_temp.notices(), 0);
select pg_temp.watch(8102, 10, 1, 9, true);
select pg_temp.watch(8102, 10, 10, 10, false);
select pg_temp.expect('watching the last one now is still news', pg_temp.notices(), 1);

rollback;
