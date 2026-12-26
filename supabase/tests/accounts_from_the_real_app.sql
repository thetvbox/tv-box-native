begin;
\ir support/helpers.sql

insert into auth.users (id, aud, role, email, email_confirmed_at) values
  ('00000000-0000-0000-0000-0000000011a1', 'authenticated', 'authenticated', 'uma@test.dev', now()),
  ('00000000-0000-0000-0000-0000000011a2', 'authenticated', 'authenticated', 'vic@test.dev', now());

create or replace function pg_temp.join_as(login text, address text, headers text) returns text language plpgsql as $$
declare outcome text := 'joined'; told text;
begin
  perform set_config('request.jwt.claims', '{"sub":"' || login || '","role":"authenticated"}', true);
  perform set_config('request.headers', headers, true);
  set local role authenticated;
  begin
    execute format('insert into public.users (id, email, username, auth_user_id) values (gen_random_uuid(), %L, %L, %L)',
      address, split_part(address, '@', 1), login);
  exception when others then
    get stacked diagnostics told = pg_exception_hint;
    outcome := told;
  end;
  reset role;
  return outcome;
end $$;

select pg_temp.expect('a web page can''t make an account', pg_temp.join_as('00000000-0000-0000-0000-0000000011a1', 'uma@test.dev',
  '{"origin":"https://thetvbox.github.io"}'), 'app_check');
select pg_temp.expect('the app can, while older versions are still about',
  pg_temp.join_as('00000000-0000-0000-0000-0000000011a1', 'uma@test.dev', '{"x-client-info":"supabase-swift"}'), 'joined');

update private.switches set is_on = true where name = 'accounts_need_app_check';
select pg_temp.expect('with the switch on, a sign-in that proved nothing is refused',
  pg_temp.join_as('00000000-0000-0000-0000-0000000011a2', 'vic@test.dev', '{}'), 'app_check');
insert into public.app_checks (auth_user_id, key_id) values ('00000000-0000-0000-0000-0000000011a2', 'a key');
select pg_temp.expect('one from the real app isn''t',
  pg_temp.join_as('00000000-0000-0000-0000-0000000011a2', 'vic@test.dev', '{}'), 'joined');

-- A challenge is good once, for its own sign-in, and not for long.
select public.start_app_check('00000000-0000-0000-0000-0000000011a1', 'first');
select public.start_app_check('00000000-0000-0000-0000-0000000011a1', 'second');
select pg_temp.expect('nobody else''s challenge is taken', public.take_app_check('00000000-0000-0000-0000-0000000011a2'), null::text);
select pg_temp.expect('the newest challenge is the one that counts', public.take_app_check('00000000-0000-0000-0000-0000000011a1'), 'second');
select pg_temp.expect('and only once', public.take_app_check('00000000-0000-0000-0000-0000000011a1'), null::text);
select public.start_app_check('00000000-0000-0000-0000-0000000011a1', 'late');
update private.app_check_challenges set expires_at = now() - interval '1 second';
select pg_temp.expect('a late answer doesn''t count', public.take_app_check('00000000-0000-0000-0000-0000000011a1'), null::text);

select pg_temp.expect('a member can''t mark themselves as the real app', pg_temp.rows_as('00000000-0000-0000-0000-0000000011a1',
  $q$insert into public.app_checks (auth_user_id, key_id) values ('00000000-0000-0000-0000-0000000011a1', 'made up')$q$), -1);
select pg_temp.expect('or turn the switch off',
  pg_temp.rows_as('00000000-0000-0000-0000-0000000011a1', 'update private.switches set is_on = false'), -1);

rollback;
