-- Run: psql "$DB_URL" -v ON_ERROR_STOP=1 -f supabase/tests/lock_down_user_data.sql
-- Everything runs in one transaction that is rolled back.
begin;

select set_config('request.jwt.claims', '{}', true);

insert into auth.users (id, aud, role, email, email_confirmed_at) values
  ('00000000-0000-0000-0000-0000000001a1', 'authenticated', 'authenticated', 'ada@test.dev', now()),
  ('00000000-0000-0000-0000-0000000001a2', 'authenticated', 'authenticated', 'bob@test.dev', now()),
  ('00000000-0000-0000-0000-0000000001a3', 'authenticated', 'authenticated', 'cy@test.dev', null),
  ('00000000-0000-0000-0000-0000000001a4', 'authenticated', 'authenticated', 'dee@test.dev', now()),
  ('00000000-0000-0000-0000-0000000001a5', 'authenticated', 'authenticated', 'dee-apple@test.dev', now()),
  ('00000000-0000-0000-0000-0000000001a6', 'authenticated', 'authenticated', 'eve@test.dev', now()),
  ('00000000-0000-0000-0000-0000000001a7', 'authenticated', 'authenticated', 'stranger@test.dev', now()),
  ('00000000-0000-0000-0000-0000000001a8', 'authenticated', 'authenticated', 'fay@test.dev', now()),
  ('00000000-0000-0000-0000-0000000001a9', 'authenticated', 'authenticated', 'nobody@test.dev', now());

insert into public.users (id, email, username, auth_user_id) values
  ('00000000-0000-0000-0000-0000000001b1', 'ada@test.dev', 'ada', null),
  ('00000000-0000-0000-0000-0000000001b2', 'bob@test.dev', 'bob', null),
  ('00000000-0000-0000-0000-0000000001b3', 'cy@test.dev', 'cy', null),
  ('00000000-0000-0000-0000-0000000001b4', 'dee@test.dev', 'dee', null),
  ('00000000-0000-0000-0000-0000000001b5', 'Eve@Test.dev', 'eve', null),
  ('00000000-0000-0000-0000-0000000001b8', 'fay@test.dev', 'fay', null);

insert into public.user_auth_links (auth_user_id, user_id, provider) values
  ('00000000-0000-0000-0000-0000000001a1', '00000000-0000-0000-0000-0000000001b1', 'passkey'),
  ('00000000-0000-0000-0000-0000000001a5', '00000000-0000-0000-0000-0000000001b4', 'apple');

update public.users set auth_user_id = '00000000-0000-0000-0000-0000000001a2' where id = '00000000-0000-0000-0000-0000000001b2';
update public.users set auth_user_id = '00000000-0000-0000-0000-0000000001a3' where id = '00000000-0000-0000-0000-0000000001b8';
delete from public.user_auth_links where user_id in ('00000000-0000-0000-0000-0000000001b2', '00000000-0000-0000-0000-0000000001b8');

insert into public.episode_watched (user_id, show_id, show_name, season_number, episode_number, watched_at) values
  ('00000000-0000-0000-0000-0000000001b2', 1, 'Severance', 1, 1, now());
insert into public.show_lists (id, user_id, name) values
  ('00000000-0000-0000-0000-0000000001c2', '00000000-0000-0000-0000-0000000001b2', 'Bob''s list');
insert into public.notifications (user_id, actor_id, actor_username, type) values
  ('00000000-0000-0000-0000-0000000001b2', '00000000-0000-0000-0000-0000000001b1', 'ada', 'follow');

delete from vault.secrets where name = 'invite_code';
select vault.create_secret('let-me-in-2026', 'invite_code');

-- Runs a statement as the given login and returns how many rows it touched, or -1 when RLS or a grant refused it.
create or replace function pg_temp.rows_as(auth_id text, statement text) returns int language plpgsql as $$
declare n int;
begin
  perform set_config('request.jwt.claims', coalesce('{"sub":"' || auth_id || '","role":"authenticated"}', '{}'), true);
  execute format('set local role %s', case when auth_id is null then 'anon' else 'authenticated' end);
  begin
    execute statement;
    get diagnostics n = row_count;
  exception when insufficient_privilege then n := -1;
  end;
  reset role;
  return n;
end $$;

-- Reads one integer as the given login, or -1 when refused.
create or replace function pg_temp.count_as(auth_id text, query text) returns int language plpgsql as $$
declare n int;
begin
  perform set_config('request.jwt.claims', coalesce('{"sub":"' || auth_id || '","role":"authenticated"}', '{}'), true);
  execute format('set local role %s', case when auth_id is null then 'anon' else 'authenticated' end);
  begin
    execute query into n;
  exception when insufficient_privilege then n := -1;
  end;
  reset role;
  return n;
end $$;

-- Fails the run when a check does not match.
create or replace function pg_temp.expect(label text, actual int, expected int) returns void language plpgsql as $$
begin
  if actual is distinct from expected then raise exception 'FAIL %: got %, expected %', label, actual, expected; end if;
  raise notice 'PASS %', label;
end $$;

-- 1. Which account each login resolves to
select pg_temp.expect('a linked login resolves through its link',
  pg_temp.count_as('00000000-0000-0000-0000-0000000001a1', $q$select count(*) from public.users where id = public.current_app_user_id() and username = 'ada'$q$), 1);
select pg_temp.expect('the older app''s users.auth_user_id still resolves',
  pg_temp.count_as('00000000-0000-0000-0000-0000000001a2', $q$select count(*) from public.users where id = public.current_app_user_id() and username = 'bob'$q$), 1);
select pg_temp.expect('an unconfirmed email resolves to nothing',
  pg_temp.count_as('00000000-0000-0000-0000-0000000001a3', $q$select count(*) from public.users where username = 'cy' and id = public.current_app_user_id()$q$), 0);
select pg_temp.expect('a confirmed email does not take over an account linked to another login',
  pg_temp.count_as('00000000-0000-0000-0000-0000000001a4', $q$select count(*) from public.users where id = public.current_app_user_id()$q$), 0);
select pg_temp.expect('a confirmed email resolves an unlinked account, ignoring case',
  pg_temp.count_as('00000000-0000-0000-0000-0000000001a6', $q$select count(*) from public.users where id = public.current_app_user_id() and username = 'eve'$q$), 1);
select pg_temp.expect('a confirmed email does not take over an account whose auth_user_id is another login',
  pg_temp.count_as('00000000-0000-0000-0000-0000000001a8', $q$select count(*) from public.users where id = public.current_app_user_id()$q$), 0);

-- 2. The anon key can do nothing with member data, not even create an account
select pg_temp.expect('anon cannot read watch history', pg_temp.count_as(null, 'select count(*) from public.episode_watched'), -1);
select pg_temp.expect('anon cannot read users', pg_temp.count_as(null, 'select count(*) from public.users'), -1);
select pg_temp.expect('anon cannot read follows', pg_temp.count_as(null, 'select count(*) from public.follows'), -1);
select pg_temp.expect('anon cannot create an account',
  pg_temp.rows_as(null, $q$insert into public.users (id, email, username) values ('00000000-0000-0000-0000-0000000001b9', 'new@test.dev', 'newbie')$q$), -1);
select pg_temp.expect('anon cannot change users',
  pg_temp.rows_as(null, $q$update public.users set username = 'x' where username = 'ada'$q$), -1);
select pg_temp.expect('anon cannot log an episode for someone',
  pg_temp.rows_as(null, $q$insert into public.episode_watched (user_id, show_id, show_name, season_number, episode_number, watched_at)
    values ('00000000-0000-0000-0000-0000000001b2', 2, 'X', 1, 1, now())$q$), -1);

-- 3. A login without an account sees nothing and needs an invite to create one
select pg_temp.expect('a login without an account reads no history',
  pg_temp.count_as('00000000-0000-0000-0000-0000000001a7', 'select count(*) from public.episode_watched'), 0);
select pg_temp.expect('a login without an account reads no members',
  pg_temp.count_as('00000000-0000-0000-0000-0000000001a7', 'select count(*) from public.users'), 0);
select pg_temp.expect('creating an account without an invite is refused',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a7', $q$insert into public.users (id, email, username, auth_user_id)
    values ('00000000-0000-0000-0000-0000000001b7', 'stranger@test.dev', 'stranger', '00000000-0000-0000-0000-0000000001a7')$q$), -1);
select pg_temp.expect('a wrong invite code is not accepted',
  pg_temp.count_as('00000000-0000-0000-0000-0000000001a7', $q$select public.redeem_invite('guess')::int$q$), 0);
select pg_temp.expect('anon cannot redeem an invite',
  pg_temp.count_as(null, $q$select public.redeem_invite('let-me-in-2026')::int$q$), -1);
select pg_temp.expect('the right invite code is accepted',
  pg_temp.count_as('00000000-0000-0000-0000-0000000001a7', $q$select public.redeem_invite(' let-me-in-2026 ')::int$q$), 1);
select pg_temp.expect('an invited login cannot create an account for another login',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a7', $q$insert into public.users (id, email, username, auth_user_id)
    values ('00000000-0000-0000-0000-0000000001b7', 'stranger@test.dev', 'stranger', '00000000-0000-0000-0000-0000000001a6')$q$), -1);
select pg_temp.expect('an invited login creates its own account',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a7', $q$insert into public.users (id, email, username, auth_user_id)
    values ('00000000-0000-0000-0000-0000000001b7', 'stranger@test.dev', 'stranger', '00000000-0000-0000-0000-0000000001a7')$q$), 1);
select pg_temp.expect('the new account is linked to its login',
  (select count(*)::int from public.user_auth_links where auth_user_id = '00000000-0000-0000-0000-0000000001a7' and user_id = '00000000-0000-0000-0000-0000000001b7'), 1);
select pg_temp.expect('the new member now reads the group',
  pg_temp.count_as('00000000-0000-0000-0000-0000000001a7', $q$select count(*) from public.episode_watched where user_id = '00000000-0000-0000-0000-0000000001b2'$q$), 1);

do $$
declare
  refused boolean := false;
begin
  perform set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000001a9","role":"authenticated"}', true);
  set local role authenticated;
  for i in 1..5 loop
    perform public.redeem_invite('wrong');
  end loop;
  begin
    perform public.redeem_invite('let-me-in-2026');
  exception when raise_exception then refused := true;
  end;
  reset role;
  if not refused then raise exception 'FAIL a sixth invite attempt within the hour was allowed'; end if;
  raise notice 'PASS invite attempts are limited';
end $$;

-- 4. Members read the group, write only their own rows
select pg_temp.expect('a member reads another member''s history',
  pg_temp.count_as('00000000-0000-0000-0000-0000000001a1', $q$select count(*) from public.episode_watched where user_id = '00000000-0000-0000-0000-0000000001b2'$q$), 1);
select pg_temp.expect('a member cannot log an episode for someone else',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a1', $q$insert into public.episode_watched (user_id, show_id, show_name, season_number, episode_number, watched_at)
    values ('00000000-0000-0000-0000-0000000001b2', 2, 'X', 1, 1, now())$q$), -1);
select pg_temp.expect('a member cannot change someone else''s row',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a1', $q$update public.episode_watched set show_name = 'hacked' where user_id = '00000000-0000-0000-0000-0000000001b2'$q$), 0);
select pg_temp.expect('a member cannot delete someone else''s row',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a1', $q$delete from public.episode_watched where user_id = '00000000-0000-0000-0000-0000000001b2'$q$), 0);
select pg_temp.expect('a member cannot change another member''s profile',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a1', $q$update public.users set username = 'pwned' where id = '00000000-0000-0000-0000-0000000001b2'$q$), 0);
select pg_temp.expect('a member logs their own episode',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a1', $q$insert into public.episode_watched (user_id, show_id, show_name, season_number, episode_number, watched_at)
    values ('00000000-0000-0000-0000-0000000001b1', 3, 'Mine', 1, 1, now())$q$), 1);
select pg_temp.expect('a member updates their own row',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a1', $q$update public.episode_watched set show_name = 'Mine!' where show_id = 3 and user_id = '00000000-0000-0000-0000-0000000001b1'$q$), 1);
select pg_temp.expect('a member upserts their own watchlist row',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a1', $q$insert into public.watchlist (user_id, show_id, show_name) values ('00000000-0000-0000-0000-0000000001b1', 7, 'W')
    on conflict (user_id, show_id) do update set show_name = excluded.show_name$q$), 1);
select pg_temp.expect('the same upsert again updates the row',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a1', $q$insert into public.watchlist (user_id, show_id, show_name) values ('00000000-0000-0000-0000-0000000001b1', 7, 'W2')
    on conflict (user_id, show_id) do update set show_name = excluded.show_name$q$), 1);
select pg_temp.expect('the older app''s login writes its own rows',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a2', $q$insert into public.watchlist (user_id, show_id, show_name) values ('00000000-0000-0000-0000-0000000001b2', 4, 'W')$q$), 1);
select pg_temp.expect('an email-only login writes its unlinked account''s rows',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a6', $q$insert into public.watchlist (user_id, show_id, show_name) values ('00000000-0000-0000-0000-0000000001b5', 4, 'W')$q$), 1);
select pg_temp.expect('an email-only login can claim its account the way the older app does',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a6', $q$update public.users set auth_user_id = '00000000-0000-0000-0000-0000000001a6' where id = '00000000-0000-0000-0000-0000000001b5'$q$), 1);
select pg_temp.expect('claiming it adds the login link',
  (select count(*)::int from public.user_auth_links where auth_user_id = '00000000-0000-0000-0000-0000000001a6' and user_id = '00000000-0000-0000-0000-0000000001b5'), 1);
select pg_temp.expect('a member deletes their own row',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a1', $q$delete from public.episode_watched where show_id = 3 and user_id = '00000000-0000-0000-0000-0000000001b1'$q$), 1);

-- 5. Owner-only tables and push registration
select pg_temp.expect('a member sees only their own notifications',
  pg_temp.count_as('00000000-0000-0000-0000-0000000001a1', 'select count(*) from public.notifications'), 0);
select pg_temp.expect('the recipient sees their notification',
  pg_temp.count_as('00000000-0000-0000-0000-0000000001a2', 'select count(*) from public.notifications'), 1);
select pg_temp.expect('a member cannot plant a push subscription for someone else',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a1', $q$insert into public.push_subscriptions (user_id, endpoint, p256dh, auth) values ('00000000-0000-0000-0000-0000000001b2', 'https://push.test/x', 'k', 'a')$q$), -1);
select pg_temp.expect('a member cannot plant an Expo token for someone else',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a1', $q$insert into public.expo_push_tokens (user_id, token, platform) values ('00000000-0000-0000-0000-0000000001b2', 'ExponentPushToken[x]', 'ios')$q$), -1);
select pg_temp.expect('a member registers a browser for push',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a1', $q$select public.register_push_subscription('https://push.test/shared', 'k1', 'a1')$q$), 1);
select pg_temp.expect('another member signing in on the same browser takes it over',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a2', $q$select public.register_push_subscription('https://push.test/shared', 'k2', 'a2')$q$), 1);
select pg_temp.expect('the browser now belongs to the second member',
  (select count(*)::int from public.push_subscriptions where endpoint = 'https://push.test/shared' and user_id = '00000000-0000-0000-0000-0000000001b2'), 1);
select pg_temp.expect('the first member no longer sees it',
  pg_temp.count_as('00000000-0000-0000-0000-0000000001a1', $q$select count(*) from public.push_subscriptions where endpoint = 'https://push.test/shared'$q$), 0);
select pg_temp.expect('a member registers a phone for push and another takes it over',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a1', $q$select public.register_expo_push_token('ExponentPushToken[shared]', 'ios')$q$)
  + pg_temp.rows_as('00000000-0000-0000-0000-0000000001a2', $q$select public.register_expo_push_token('ExponentPushToken[shared]', 'ios')$q$), 2);
select pg_temp.expect('the phone now belongs to the second member',
  (select count(*)::int from public.expo_push_tokens where token = 'ExponentPushToken[shared]' and user_id = '00000000-0000-0000-0000-0000000001b2'), 1);
select pg_temp.expect('a login without an account cannot register for push',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a9', $q$select public.register_push_subscription('https://push.test/y', 'k', 'a')$q$), -1);

-- 6. Follows, lists, and streaming overrides
select pg_temp.expect('a member follows as themselves',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a1', $q$insert into public.follows (follower_id, followed_id) values ('00000000-0000-0000-0000-0000000001b1', '00000000-0000-0000-0000-0000000001b2')$q$), 1);
select pg_temp.expect('a member cannot follow on someone else''s behalf',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a1', $q$insert into public.follows (follower_id, followed_id) values ('00000000-0000-0000-0000-0000000001b2', '00000000-0000-0000-0000-0000000001b1')$q$), -1);
select pg_temp.expect('a member cannot add to someone else''s list',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a1', $q$insert into public.show_list_items (list_id, show_id, show_name) values ('00000000-0000-0000-0000-0000000001c2', 5, 'L')$q$), -1);
select pg_temp.expect('a list owner adds to their list',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a2', $q$insert into public.show_list_items (list_id, show_id, show_name) values ('00000000-0000-0000-0000-0000000001c2', 5, 'L')$q$), 1);
select pg_temp.expect('a streaming override must name its real author',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a1', $q$insert into public.show_streaming_overrides (show_id, provider_name, updated_by) values (999000006, 'Netflix', '00000000-0000-0000-0000-0000000001b2')$q$), -1);
select pg_temp.expect('a member sets a streaming override as themselves',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a1', $q$insert into public.show_streaming_overrides (show_id, provider_name, updated_by) values (999000006, 'Netflix', '00000000-0000-0000-0000-0000000001b1')$q$), 1);
select pg_temp.expect('another member corrects the override as themselves',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a2', $q$insert into public.show_streaming_overrides (show_id, provider_name, updated_by) values (999000006, 'Max', '00000000-0000-0000-0000-0000000001b2')
    on conflict (show_id) do update set provider_name = excluded.provider_name, updated_by = excluded.updated_by$q$), 1);
select pg_temp.expect('a login without an account cannot set an override',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000001a9', $q$update public.show_streaming_overrides set provider_name = 'x' where show_id = 999000006$q$), 0);

rollback;
