begin;
\ir support/helpers.sql

-- Six members a week old and one from today; Severance has five watchers, Lost four, and Andor five only with the new one.
select set_config('request.jwt.claims', '{}', true);
create or replace function pg_temp.member(n int) returns uuid language sql as $$
  select ('00000000-0000-0000-0000-00000000fc0' || n)::uuid
$$;
insert into public.users (id, email, username, created_at)
  select pg_temp.member(n), n || '@popular.dev', 'popular' || n, now() - case when n = 7 then interval '1 hour' else interval '7 days' end
  from generate_series(1, 7) n;
insert into auth.users (id, aud, role, email, email_confirmed_at) values
  ('00000000-0000-0000-0000-00000000fd01', 'authenticated', 'authenticated', '1@popular.dev', now());
insert into public.user_auth_links (auth_user_id, user_id, provider)
  values ('00000000-0000-0000-0000-00000000fd01', pg_temp.member(1), 'passkey');

insert into public.episode_watched (user_id, show_id, show_name, show_poster_path, season_number, episode_number, watched_at)
  select pg_temp.member(n), 9001, case when n = 5 then 'Words of my own' else 'Severance' end, '/severance.jpg', 1, episode, now() - interval '1 day'
  from generate_series(1, 5) n, generate_series(1, 3) episode;
insert into public.show_started (user_id, show_id, show_name) select pg_temp.member(n), 9002, 'Lost' from generate_series(1, 4) n;
insert into public.show_started (user_id, show_id, show_name) select pg_temp.member(n), 9003, 'Andor' from generate_series(4, 7) n;
insert into public.episode_watched (user_id, show_id, show_name, season_number, episode_number, watched_at)
  values (pg_temp.member(1), 9003, 'Andor', 1, 1, now());
insert into public.episode_watched (user_id, show_id, show_name, season_number, episode_number, watched_at, watched_at_unknown)
  select pg_temp.member(n), 9004, 'Undated', 1, 1, now(), true from generate_series(1, 6) n;
insert into public.episode_watched (user_id, show_id, show_name, season_number, episode_number, watched_at)
  select pg_temp.member(n), 9005, 'Last Month', 1, 1, now() - interval '30 days' from generate_series(1, 6) n;

select private.work_out_popular_shows();
select pg_temp.expect('a show five members watched is listed with how many',
  (select show_name || ' ' || members || ' ' || show_poster_path from public.popular_shows where show_id = 9001), 'Severance 5 /severance.jpg');
select pg_temp.expect('four members aren''t enough', (select count(*)::int from public.popular_shows where show_id = 9002), 0);
select pg_temp.expect('an account from today doesn''t count', (select count(*)::int from public.popular_shows where show_id = 9003), 0);
select pg_temp.expect('undated marks don''t count', (select count(*)::int from public.popular_shows where show_id = 9004), 0);
select pg_temp.expect('nor does last month', (select count(*)::int from public.popular_shows where show_id = 9005), 0);
select pg_temp.expect('members read it',
  pg_temp.count_as('00000000-0000-0000-0000-00000000fd01', 'select count(*) from public.popular_shows where show_id = 9001'), 1);
select pg_temp.expect('and can''t change it',
  pg_temp.rows_as('00000000-0000-0000-0000-00000000fd01', 'delete from public.popular_shows'), -1);
select pg_temp.expect('it names no one', (select count(*)::int from information_schema.columns
  where table_schema = 'public' and table_name = 'popular_shows' and column_name ~ 'user|member_id|login'), 0);

delete from public.episode_watched where show_id = 9001 and user_id = pg_temp.member(5);
select private.work_out_popular_shows();
select pg_temp.expect('it leaves once fewer than five watch it', (select count(*)::int from public.popular_shows where show_id = 9001), 0);

rollback;
