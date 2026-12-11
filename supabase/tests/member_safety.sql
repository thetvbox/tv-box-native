begin;

select set_config('request.jwt.claims', '{}', true);

insert into auth.users (id, aud, role, email, email_confirmed_at) values
  ('00000000-0000-0000-0000-0000000005a1', 'authenticated', 'authenticated', 'ann@safety.dev', now()),
  ('00000000-0000-0000-0000-0000000005a2', 'authenticated', 'authenticated', 'ben@safety.dev', now()),
  ('00000000-0000-0000-0000-0000000005a3', 'authenticated', 'authenticated', 'cal@safety.dev', now());

insert into public.users (id, email, username) values
  ('00000000-0000-0000-0000-0000000005b1', 'ann@safety.dev', 'ann'),
  ('00000000-0000-0000-0000-0000000005b2', 'ben@safety.dev', 'ben'),
  ('00000000-0000-0000-0000-0000000005b3', 'cal@safety.dev', 'cal');

insert into public.user_auth_links (auth_user_id, user_id, provider) values
  ('00000000-0000-0000-0000-0000000005a1', '00000000-0000-0000-0000-0000000005b1', 'passkey'),
  ('00000000-0000-0000-0000-0000000005a2', '00000000-0000-0000-0000-0000000005b2', 'passkey'),
  ('00000000-0000-0000-0000-0000000005a3', '00000000-0000-0000-0000-0000000005b3', 'passkey');

insert into public.follows (follower_id, followed_id) values
  ('00000000-0000-0000-0000-0000000005b1', '00000000-0000-0000-0000-0000000005b2'),
  ('00000000-0000-0000-0000-0000000005b2', '00000000-0000-0000-0000-0000000005b1'),
  ('00000000-0000-0000-0000-0000000005b3', '00000000-0000-0000-0000-0000000005b1');

insert into public.episode_watched (user_id, show_id, show_name, season_number, episode_number, watched_at) values
  ('00000000-0000-0000-0000-0000000005b1', 1, 'Severance', 1, 1, now()),
  ('00000000-0000-0000-0000-0000000005b2', 1, 'Severance', 1, 1, now()),
  ('00000000-0000-0000-0000-0000000005b3', 1, 'Severance', 1, 1, now());

create or replace function pg_temp.rows_as(auth_id text, statement text) returns int language plpgsql as $$
declare n int;
begin
  perform set_config('request.jwt.claims', '{"sub":"' || auth_id || '","role":"authenticated"}', true);
  set local role authenticated;
  begin
    execute statement;
    get diagnostics n = row_count;
  exception when insufficient_privilege or check_violation then n := -1;
  end;
  reset role;
  return n;
end $$;

create or replace function pg_temp.count_as(auth_id text, query text) returns int language plpgsql as $$
declare n int;
begin
  perform set_config('request.jwt.claims', '{"sub":"' || auth_id || '","role":"authenticated"}', true);
  set local role authenticated;
  begin
    execute query into n;
  exception when insufficient_privilege then n := -1;
  end;
  reset role;
  return n;
end $$;

create or replace function pg_temp.expect(label text, actual int, expected int) returns void language plpgsql as $$
begin
  if actual is distinct from expected then raise exception 'FAIL %: got %, expected %', label, actual, expected; end if;
  raise notice 'PASS %', label;
end $$;

select pg_temp.expect('a member cannot block for someone else',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000005a3', $q$insert into public.blocks (blocker_id, blocked_id)
    values ('00000000-0000-0000-0000-0000000005b1', '00000000-0000-0000-0000-0000000005b3')$q$), -1);
select pg_temp.expect('a member blocks another',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000005a1', $q$insert into public.blocks (blocker_id, blocked_id)
    values ('00000000-0000-0000-0000-0000000005b1', '00000000-0000-0000-0000-0000000005b2')$q$), 1);
select pg_temp.expect('a block ends the follows both ways',
  (select count(*)::int from public.follows where '00000000-0000-0000-0000-0000000005b2' in (follower_id, followed_id)), 0);
select pg_temp.expect('a block leaves other follows alone',
  (select count(*)::int from public.follows where follower_id = '00000000-0000-0000-0000-0000000005b3'), 1);
select pg_temp.expect('the blocker sees the block',
  pg_temp.count_as('00000000-0000-0000-0000-0000000005a1', 'select count(*) from public.blocks'), 1);
select pg_temp.expect('the blocked member cannot see who blocked them',
  pg_temp.count_as('00000000-0000-0000-0000-0000000005a2', 'select count(*) from public.blocks'), 0);
select pg_temp.expect('the blocked member cannot follow the blocker',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000005a2', $q$insert into public.follows (follower_id, followed_id)
    values ('00000000-0000-0000-0000-0000000005b2', '00000000-0000-0000-0000-0000000005b1')$q$), -1);
select pg_temp.expect('the blocker cannot follow the member they blocked',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000005a1', $q$insert into public.follows (follower_id, followed_id)
    values ('00000000-0000-0000-0000-0000000005b1', '00000000-0000-0000-0000-0000000005b2')$q$), -1);
select pg_temp.expect('someone outside the block can still follow',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000005a3', $q$insert into public.follows (follower_id, followed_id)
    values ('00000000-0000-0000-0000-0000000005b3', '00000000-0000-0000-0000-0000000005b2')$q$), 1);
select pg_temp.expect('the blocker no longer sees the blocked member''s activity',
  pg_temp.count_as('00000000-0000-0000-0000-0000000005a1', $q$select count(*) from public.episode_watched
    where user_id = '00000000-0000-0000-0000-0000000005b2'$q$), 0);
select pg_temp.expect('the blocked member no longer sees the blocker''s activity',
  pg_temp.count_as('00000000-0000-0000-0000-0000000005a2', $q$select count(*) from public.episode_watched
    where user_id = '00000000-0000-0000-0000-0000000005b1'$q$), 0);
select pg_temp.expect('both still see their own activity and everyone else''s',
  pg_temp.count_as('00000000-0000-0000-0000-0000000005a1', $q$select count(*) from public.episode_watched
    where user_id::text like '%5b_'$q$), 2);
select pg_temp.expect('someone outside the block sees both',
  pg_temp.count_as('00000000-0000-0000-0000-0000000005a3', $q$select count(*) from public.episode_watched
    where user_id::text like '%5b_'$q$), 3);
select pg_temp.expect('the blocked member sees no follows of the blocker',
  pg_temp.count_as('00000000-0000-0000-0000-0000000005a2', $q$select count(*) from public.follows
    where '00000000-0000-0000-0000-0000000005b1' in (follower_id, followed_id)$q$), 0);
select pg_temp.expect('only the blocker can unblock',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000005a2', 'delete from public.blocks'), 0);
select pg_temp.expect('the blocker unblocks',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000005a1', 'delete from public.blocks'), 1);
select pg_temp.expect('after unblocking their activity shows again',
  pg_temp.count_as('00000000-0000-0000-0000-0000000005a1', $q$select count(*) from public.episode_watched
    where user_id = '00000000-0000-0000-0000-0000000005b2'$q$), 1);
select pg_temp.expect('after unblocking they can follow again',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000005a1', $q$insert into public.follows (follower_id, followed_id)
    values ('00000000-0000-0000-0000-0000000005b1', '00000000-0000-0000-0000-0000000005b2')$q$), 1);

select pg_temp.expect('a member reports another',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000005a1', $q$insert into public.member_reports (reported_id, reason, details)
    values ('00000000-0000-0000-0000-0000000005b2', 'harassment', 'Rude list names')$q$), 1);
select pg_temp.expect('the report is filed under the reporter',
  (select count(*)::int from public.member_reports where reporter_id = '00000000-0000-0000-0000-0000000005b1'), 1);
select pg_temp.expect('members cannot read reports',
  pg_temp.count_as('00000000-0000-0000-0000-0000000005a1', 'select count(*) from public.member_reports'), -1);
select pg_temp.expect('a report cannot be filed as someone else',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000005a1', $q$insert into public.member_reports (reporter_id, reported_id, reason)
    values ('00000000-0000-0000-0000-0000000005b3', '00000000-0000-0000-0000-0000000005b2', 'spam')$q$), -1);
select pg_temp.expect('a report needs a known reason',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000005a1', $q$insert into public.member_reports (reported_id, reason)
    values ('00000000-0000-0000-0000-0000000005b2', 'boring')$q$), -1);
select pg_temp.expect('members cannot see who moderates',
  pg_temp.count_as('00000000-0000-0000-0000-0000000005a1', 'select count(*) from public.moderators'), -1);

select pg_temp.expect('a slur in a name is refused, whatever its case and separators',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000005a1', $q$update public.users set preferred_name = 'big_Fag'
    where id = '00000000-0000-0000-0000-0000000005b1'$q$), -1);
select pg_temp.expect('a name that only contains such letters is fine',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000005a1', $q$update public.users set preferred_name = 'Faguni'
    where id = '00000000-0000-0000-0000-0000000005b1'$q$), 1);
select pg_temp.expect('an explicit list name is refused',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000005a1', $q$insert into public.show_lists (user_id, name)
    values ('00000000-0000-0000-0000-0000000005b1', 'Porn night')$q$), -1);
select pg_temp.expect('an ordinary list name is saved',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000005a1', $q$insert into public.show_lists (user_id, name)
    values ('00000000-0000-0000-0000-0000000005b1', 'Analysis of crime dramas')$q$), 1);
select pg_temp.expect('an empty name is not objectionable', private.is_objectionable(null)::int, 0);

rollback;
