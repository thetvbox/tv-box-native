begin;
\ir support/helpers.sql

-- However many people a member could see, who's asking is worked out only once by each rule.
select set_config('request.jwt.claims', '{}', true);
insert into auth.users (id, aud, role, email, email_confirmed_at)
  values ('00000000-0000-0000-0000-00000000ca01', 'authenticated', 'authenticated', 'once@people.dev', now());
insert into public.users (id, email, username, is_open)
  select ('00000000-0000-0000-0000-00000000cb' || lpad(n::text, 2, '0'))::uuid, 'once' || n || '@people.dev', 'once_' || n, n > 1
  from generate_series(1, 40) n;
insert into public.user_auth_links (auth_user_id, user_id, provider)
  values ('00000000-0000-0000-0000-00000000ca01', '00000000-0000-0000-0000-00000000cb01', 'passkey');
insert into public.follows (follower_id, followed_id)
  select '00000000-0000-0000-0000-00000000cb01', ('00000000-0000-0000-0000-00000000cb' || lpad(n::text, 2, '0'))::uuid
  from generate_series(2, 20) n;
insert into public.blocks (blocker_id, blocked_id)
  values ('00000000-0000-0000-0000-00000000cb01', '00000000-0000-0000-0000-00000000cb40');

-- Stands in for the real one here, counting how often it's asked.
create or replace function private.current_app_user_id() returns uuid language plpgsql stable security definer set search_path = '' as $$
begin
  perform set_config('test.times_asked', (coalesce(nullif(current_setting('test.times_asked', true), ''), '0')::int + 1)::text, true);
  return '00000000-0000-0000-0000-00000000cb01'::uuid;
end $$;
create or replace function pg_temp.times_asked_who() returns int language sql as $$ select current_setting('test.times_asked', true)::int $$;
select set_config('test.times_asked', '0', true);
select set_config('request.jwt.claims', '{"sub": "00000000-0000-0000-0000-00000000ca01"}', true);

do $$
declare
  before int := pg_temp.times_asked_who();
begin
  perform pg_temp.expect('she sees everyone open but the one she blocked', cardinality(private.members_i_can_see())::int, 39);
  perform pg_temp.expect('once for the rule, once for blocks', pg_temp.times_asked_who() - before, 2);
  before := pg_temp.times_asked_who();
  perform pg_temp.expect('she knows the one she blocked too', cardinality(private.members_i_know())::int, 40);
  perform pg_temp.expect('twice for each of the two rules', pg_temp.times_asked_who() - before, 4);
  before := pg_temp.times_asked_who();
  perform pg_temp.expect('searching finds up to 20 of them', (select count(*) from private.find_members('once'))::int, 20);
  perform pg_temp.expect('once to let her search, once for blocks', pg_temp.times_asked_who() - before, 2);
  before := pg_temp.times_asked_who();
  perform pg_temp.expect('her own list has everyone she follows',
    (select count(*) from private.follow_list('00000000-0000-0000-0000-00000000cb01', false))::int, 19);
  perform pg_temp.expect('twice to see her, once for blocks', pg_temp.times_asked_who() - before, 3);
end $$;

rollback;
