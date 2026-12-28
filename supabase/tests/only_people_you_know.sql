begin;
\ir support/helpers.sql

-- Ann is private; Ben follows her, Cal is a stranger, Dee is open to anyone, and Eve is blocked by Ann.
select set_config('request.jwt.claims', '{}', true);
create or replace function pg_temp.login(who text) returns text language sql as $$
  select '00000000-0000-0000-0000-00000000fa' || who
$$;
create or replace function pg_temp.member(who text) returns text language sql as $$
  select '00000000-0000-0000-0000-00000000fb' || who
$$;
insert into auth.users (id, aud, role, email, email_confirmed_at)
  select pg_temp.login(who)::uuid, 'authenticated', 'authenticated', who || '@people.dev', now() from unnest(array['01', '02', '03', '04', '05']) who;
insert into public.users (id, email, username, first_name, last_name, preferred_name, is_open) values
  (pg_temp.member('01')::uuid, '01@people.dev', 'ann_reads', 'Annabel', 'Secret', 'Bookworm', false),
  (pg_temp.member('02')::uuid, '02@people.dev', 'ben', 'Ben', 'Hidden', null, false),
  (pg_temp.member('03')::uuid, '03@people.dev', 'cal', null, null, null, false),
  (pg_temp.member('04')::uuid, '04@people.dev', 'dee', 'Dee Annis', null, 'Sunny', true),
  (pg_temp.member('05')::uuid, '05@people.dev', 'eve', null, null, null, false);
insert into public.user_auth_links (auth_user_id, user_id, provider)
  select pg_temp.login(who)::uuid, pg_temp.member(who)::uuid, 'passkey' from unnest(array['01', '02', '03', '04', '05']) who;
insert into public.follows (follower_id, followed_id) values (pg_temp.member('02')::uuid, pg_temp.member('01')::uuid);
insert into public.blocks (blocker_id, blocked_id) values (pg_temp.member('01')::uuid, pg_temp.member('05')::uuid);
delete from public.notifications;

insert into public.episode_watched (user_id, show_id, show_name, season_number, episode_number, watched_at)
  select pg_temp.member(who)::uuid, 1, 'Severance', 1, 1, now() from unnest(array['01', '04']) who;
insert into public.episode_ratings (user_id, show_id, show_name, season_number, episode_number, rating)
  values (pg_temp.member('01')::uuid, 1, 'Severance', 1, 1, 5);
insert into public.season_ratings (user_id, show_id, show_name, season_number, rating) values (pg_temp.member('01')::uuid, 1, 'Severance', 1, 5);
insert into public.show_ratings (user_id, show_id, show_name, rating) values (pg_temp.member('01')::uuid, 1, 'Severance', 5);
insert into public.show_dropped (user_id, show_id, show_name) values (pg_temp.member('01')::uuid, 2, 'Lost');
insert into public.show_started (user_id, show_id, show_name) values (pg_temp.member('01')::uuid, 3, 'Andor');
insert into public.show_watching_dismissed (user_id, show_id) values (pg_temp.member('01')::uuid, 4);
insert into public.show_rewatches (user_id, show_id, show_name, rewatched_at) values (pg_temp.member('01')::uuid, 1, 'Severance', now());
insert into public.watchlist (user_id, show_id, show_name) values (pg_temp.member('01')::uuid, 5, 'Dark');
insert into public.show_lists (id, user_id, name) values (pg_temp.member('c1')::uuid, pg_temp.member('01')::uuid, 'Comfort');
insert into public.show_list_items (list_id, show_id, show_name) values (pg_temp.member('c1')::uuid, 1, 'Severance');

-- Every table of what Ann watched, for everyone who might look.
do $$
declare
  t text;
  owned text;
begin
  foreach t in array array[
    'episode_ratings', 'episode_watched', 'season_ratings', 'show_dropped', 'show_lists', 'show_ratings', 'show_rewatches',
    'show_started', 'show_watching_dismissed', 'watchlist', 'episode_watched_show_summary'
  ] loop
    owned := format('select count(*) from public.%I where user_id = %L', t, pg_temp.member('01'));
    perform pg_temp.expect(t || ': Ann sees her own', pg_temp.count_as(pg_temp.login('01'), owned), 1);
    perform pg_temp.expect(t || ': a follower sees it', pg_temp.count_as(pg_temp.login('02'), owned), 1);
    perform pg_temp.expect(t || ': a stranger does not', pg_temp.count_as(pg_temp.login('03'), owned), 0);
    perform pg_temp.expect(t || ': someone blocked does not', pg_temp.count_as(pg_temp.login('05'), owned), 0);
    perform pg_temp.expect(t || ': nobody signed out does', pg_temp.count_as(null, owned), -1);
  end loop;
end $$;
select pg_temp.expect('a stranger cannot see what is on her list', pg_temp.count_as(pg_temp.login('03'), 'select count(*) from public.show_list_items'), 0);
select pg_temp.expect('a follower can', pg_temp.count_as(pg_temp.login('02'), 'select count(*) from public.show_list_items'), 1);
select pg_temp.expect('anyone sees someone open to anyone',
  pg_temp.count_as(pg_temp.login('03'), format('select count(*) from public.episode_watched where user_id = %L', pg_temp.member('04'))), 1);

-- Names, for people who have a reason to know them.
select pg_temp.expect('a stranger is not listed',
  pg_temp.count_as(pg_temp.login('03'), format('select count(*) from public.users where id = %L', pg_temp.member('01'))), 0);
select pg_temp.expect('a stranger sees only themselves and people open to anyone',
  pg_temp.count_as(pg_temp.login('03'), $q$select count(*) from public.users where id::text like '%fb0_'$q$), 2);
select pg_temp.expect('a follower is known to who they follow',
  pg_temp.count_as(pg_temp.login('01'), format('select count(*) from public.users where id = %L', pg_temp.member('02'))), 1);
select pg_temp.expect('Ann still sees the name of someone she blocked, to unblock them',
  pg_temp.count_as(pg_temp.login('01'), format('select count(*) from public.users where id = %L', pg_temp.member('05'))), 1);
select pg_temp.expect('and they do not see hers',
  pg_temp.count_as(pg_temp.login('05'), format('select count(*) from public.users where id = %L', pg_temp.member('01'))), 0);
select pg_temp.expect('a stranger sees none of her follows',
  pg_temp.count_as(pg_temp.login('03'), format('select count(*) from public.follows where %L in (follower_id, followed_id)', pg_temp.member('01'))), 0);

-- Searching.
create or replace function pg_temp.found(who text, typed text) returns text language plpgsql as $$
declare answer text;
begin
  perform set_config('request.jwt.claims', '{"sub":"' || pg_temp.login(who) || '","role":"authenticated"}', true);
  set local role authenticated;
  select string_agg(username, ' ') into answer from public.find_members(typed);
  reset role;
  return coalesce(answer, 'nobody');
end $$;
select pg_temp.expect('a username is found by its start', pg_temp.found('03', 'ANN_'), 'ann_reads');
select pg_temp.expect('usernames come before names', pg_temp.found('03', 'ann'), 'ann_reads dee');
select pg_temp.expect('an @ is fine', pg_temp.found('03', '@ben'), 'ben');
select pg_temp.expect('a last name finds nobody', pg_temp.found('03', 'secret'), 'nobody');
select pg_temp.expect('nor does the name Home greets someone by', pg_temp.found('03', 'bookworm'), 'nobody');
select pg_temp.expect('one letter finds nobody', pg_temp.found('03', 'a'), 'nobody');
select pg_temp.expect('a wildcard finds nobody', pg_temp.found('03', '%%'), 'nobody');
select pg_temp.expect('someone blocked finds nobody', pg_temp.found('05', 'ann_reads'), 'nobody');
select pg_temp.expect('you don''t find yourself', pg_temp.found('02', 'ben'), 'nobody');
update public.users set is_findable = false where id = pg_temp.member('01')::uuid;
select pg_temp.expect('someone who opted out isn''t found', pg_temp.found('03', 'ann_reads'), 'nobody');
select pg_temp.expect('a card shows no last name',
  pg_temp.count_as(pg_temp.login('03'), $q$select count(*) from public.member_profile('ben') p where p::text ilike '%hidden%'$q$), 0);
select pg_temp.expect('or a display name, only the first',
  pg_temp.count_as(pg_temp.login('03'), $q$select count(*) from public.member_profile('dee') p where p.preferred_name = 'Dee Annis'$q$), 1);
select pg_temp.expect('their link still opens, closed, with how many follow them',
  pg_temp.count_as(pg_temp.login('03'), $q$select count(*) from public.member_profile('Ann_Reads') where not can_see and followers = 1 and following = 0$q$), 1);
select pg_temp.expect('a follower''s is open',
  pg_temp.count_as(pg_temp.login('02'), $q$select count(*) from public.member_profile('ann_reads') where can_see$q$), 1);
select pg_temp.expect('someone blocked opens nothing', pg_temp.count_as(pg_temp.login('05'), $q$select count(*) from public.member_profile('ann_reads')$q$), 0);
select pg_temp.expect('a stranger can''t list her followers',
  pg_temp.count_as(pg_temp.login('03'), format('select count(*) from public.follow_list(%L, true)', pg_temp.member('01'))), 0);
select pg_temp.expect('a follower can',
  pg_temp.count_as(pg_temp.login('02'), format('select count(*) from public.follow_list(%L, true)', pg_temp.member('01'))), 1);

-- Asking.
create or replace function pg_temp.ask(who text, whom text) returns text language plpgsql as $$
declare
  answer text;
  target uuid := pg_temp.member(whom);
begin
  perform set_config('request.jwt.claims', '{"sub":"' || pg_temp.login(who) || '","role":"authenticated"}', true);
  set local role authenticated;
  begin
    select public.ask_to_follow(target) into answer;
  exception when no_data_found then answer := 'no one';
  end;
  reset role;
  return answer;
end $$;
select pg_temp.expect('following directly is refused', pg_temp.rows_as(pg_temp.login('03'),
  format('insert into public.follows (follower_id, followed_id) values (%L, %L)', pg_temp.member('03'), pg_temp.member('01'))), -1);
select pg_temp.expect('asking someone private waits', pg_temp.ask('03', '01'), 'requested');
select pg_temp.expect('asking again changes nothing', pg_temp.ask('03', '01'), 'requested');
select pg_temp.expect('and tells her once',
  (select count(*)::int from public.notifications where user_id = pg_temp.member('01')::uuid and type = 'follow_request'), 1);
select pg_temp.expect('someone open to anyone is followed at once', pg_temp.ask('03', '04'), 'following');
select pg_temp.expect('someone blocked can''t ask', pg_temp.ask('05', '01'), 'no one');
select pg_temp.expect('nobody asks themselves', pg_temp.ask('01', '01'), 'no one');
select pg_temp.expect('waiting shows nothing yet',
  pg_temp.count_as(pg_temp.login('03'), format('select count(*) from public.episode_watched where user_id = %L', pg_temp.member('01'))), 0);
select pg_temp.expect('she sees who asked', pg_temp.count_as(pg_temp.login('01'), $q$select count(*) from public.requests_to_follow_me() where username = 'cal'$q$), 1);
select pg_temp.expect('and he sees that he asked', pg_temp.count_as(pg_temp.login('03'), 'select count(*) from public.people_i_asked_to_follow()'), 1);
select pg_temp.expect('nobody reads the requests themselves', pg_temp.count_as(pg_temp.login('01'), 'select count(*) from public.follow_requests'), -1);

-- Notices older versions can't read stay out of their way.
select pg_temp.expect('an older version doesn''t see the notice', pg_temp.count_as(pg_temp.login('01'), 'select count(*) from public.notifications'), 0);
select set_config('request.headers', '{"x-tvbox-notices":"2"}', true);
select pg_temp.expect('this one does', pg_temp.count_as(pg_temp.login('01'), 'select count(*) from public.notifications'), 1);
select pg_temp.expect('but not someone else''s', pg_temp.count_as(pg_temp.login('02'), $q$select count(*) from public.notifications where type = 'follow_request'$q$), 0);

-- Answering.
create or replace function pg_temp.answer(who text, whom text, yes boolean) returns int language sql as $$
  select pg_temp.count_as(pg_temp.login(who), format('select public.answer_follow_request(%L, %L)::int', pg_temp.member(whom), yes))
$$;
select pg_temp.expect('nobody lets themselves in', pg_temp.answer('03', '01', true), 0);
select pg_temp.expect('she turns him down', pg_temp.answer('01', '03', false), 1);
select pg_temp.expect('he can''t tell', pg_temp.count_as(pg_temp.login('03'), 'select count(*) from public.people_i_asked_to_follow()'), 1);
select pg_temp.expect('and isn''t told', (select count(*)::int from public.notifications where user_id = pg_temp.member('03')::uuid), 0);
select pg_temp.expect('asking again after that waits as before', pg_temp.ask('03', '01'), 'requested');
select pg_temp.expect('without asking her again', pg_temp.count_as(pg_temp.login('01'), 'select count(*) from public.requests_to_follow_me()'), 0);
select pg_temp.count_as(pg_temp.login('03'), format('select 1 from public.take_back_follow_request(%L)', pg_temp.member('01')));
select pg_temp.expect('he takes it back', pg_temp.count_as(pg_temp.login('03'), 'select count(*) from public.people_i_asked_to_follow()'), 0);
select pg_temp.expect('and can ask once more', pg_temp.ask('03', '01'), 'requested');
select pg_temp.expect('which waits for her', pg_temp.count_as(pg_temp.login('01'), 'select count(*) from public.requests_to_follow_me()'), 1);
select pg_temp.expect('without another notice that week',
  (select count(*)::int from public.notifications where user_id = pg_temp.member('01')::uuid and type = 'follow_request'), 0);
select pg_temp.expect('she lets him in', pg_temp.answer('01', '03', true), 1);
select pg_temp.expect('he sees her shows',
  pg_temp.count_as(pg_temp.login('03'), format('select count(*) from public.episode_watched where user_id = %L', pg_temp.member('01'))), 1);
select pg_temp.expect('and is told',
  (select count(*)::int from public.notifications where user_id = pg_temp.member('03')::uuid and type = 'follow_accepted'), 1);
select pg_temp.expect('she isn''t told of the follow she allowed',
  (select count(*)::int from public.notifications where user_id = pg_temp.member('01')::uuid), 0);
select pg_temp.expect('answering twice does nothing', pg_temp.answer('01', '03', true), 0);

-- Leaving.
select pg_temp.count_as(pg_temp.login('01'), format('select 1 from public.remove_follower(%L)', pg_temp.member('03')));
select pg_temp.expect('a removed follower sees nothing',
  pg_temp.count_as(pg_temp.login('03'), format('select count(*) from public.episode_watched where user_id = %L', pg_temp.member('01'))), 0);
select pg_temp.expect('and may ask again', pg_temp.ask('03', '01'), 'requested');
select pg_temp.expect('a block takes the request with it', pg_temp.rows_as(pg_temp.login('03'),
  format('insert into public.blocks (blocker_id, blocked_id) values (%L, %L)', pg_temp.member('03'), pg_temp.member('01'))), 1);
select pg_temp.expect('nothing waits', pg_temp.count_as(pg_temp.login('01'), 'select count(*) from public.requests_to_follow_me()'), 0);

-- Only your own choice is yours to make.
select pg_temp.expect('a member opens their own profile', pg_temp.rows_as(pg_temp.login('02'),
  format('update public.users set is_open = true where id = %L', pg_temp.member('02'))), 1);
select pg_temp.expect('and nobody else''s', pg_temp.rows_as(pg_temp.login('02'),
  format('update public.users set is_open = true where id = %L', pg_temp.member('01'))), 0);

-- Signed out, there's nothing to call.
select pg_temp.expect('signed out, nobody searches', pg_temp.count_as(null, $q$select count(*) from public.find_members('ann')$q$), -1);
select pg_temp.expect('or opens a profile', pg_temp.count_as(null, $q$select count(*) from public.member_profile('ann_reads')$q$), -1);

-- Thirty requests a day.
do $$
begin
  update private.attempts set count = 30 where kind = 'follow-request' and key = pg_temp.member('04');
  insert into private.attempts (kind, key, count) values ('follow-request', pg_temp.member('04'), 30) on conflict do nothing;
  begin
    perform pg_temp.ask('04', '02');
    raise exception 'FAIL the 31st request went through';
  exception when configuration_limit_exceeded then raise notice 'PASS the 31st request in a day is refused';
  end;
end $$;

rollback;
