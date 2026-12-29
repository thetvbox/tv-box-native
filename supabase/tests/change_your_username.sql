begin;
\ir support/helpers.sql

select set_config('request.jwt.claims', '{}', true);
insert into auth.users (id, aud, role, email, email_confirmed_at) values
  ('00000000-0000-0000-0000-000000000da1', 'authenticated', 'authenticated', 'kit@test.dev', now()),
  ('00000000-0000-0000-0000-000000000da2', 'authenticated', 'authenticated', 'lou@test.dev', now()),
  ('00000000-0000-0000-0000-000000000da3', 'authenticated', 'authenticated', 'new@test.dev', now());
insert into public.users (id, email, username, auth_user_id) values
  ('00000000-0000-0000-0000-000000000db1', 'kit@test.dev', 'kit_one', '00000000-0000-0000-0000-000000000da1'),
  ('00000000-0000-0000-0000-000000000db2', 'lou@test.dev', 'lou', '00000000-0000-0000-0000-000000000da2');
insert into public.notifications (user_id, actor_id, actor_username, type) values
  ('00000000-0000-0000-0000-000000000db2', '00000000-0000-0000-0000-000000000db1', 'kit_one', 'follow');

-- What a change came to: how many rows it touched, or why it was refused.
create or replace function pg_temp.rename_as(auth_id text, wanted text) returns text language plpgsql as $$
declare
  answer text;
begin
  perform set_config('request.jwt.claims', '{"sub":"' || auth_id || '","role":"authenticated"}', true);
  set local role authenticated;
  begin
    update public.users set username = wanted where id = public.current_app_user_id();
    answer := case when found then 'changed' else 'nothing' end;
  exception
    when unique_violation then answer := 'taken';
    when check_violation then answer := 'refused';
    when configuration_limit_exceeded then answer := 'too many';
  end;
  reset role;
  return answer;
end $$;
create or replace function pg_temp.opens(p_username text) returns text language plpgsql as $$
declare
  found_name text;
begin
  perform set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-000000000da2","role":"authenticated"}', true);
  set local role authenticated;
  select username into found_name from public.member_profile(p_username);
  reset role;
  return found_name;
end $$;

select pg_temp.expect('a member changes their username', pg_temp.rename_as('00000000-0000-0000-0000-000000000da1', 'Kit_Two'), 'changed');
select pg_temp.expect('what they did before carries the new one', (select actor_username from public.notifications
  where actor_id = '00000000-0000-0000-0000-000000000db1'), 'Kit_Two');
select pg_temp.expect('a link with the old one opens the same person', pg_temp.opens('KIT_one'), 'Kit_Two');
select pg_temp.expect('nobody else can take the old one', pg_temp.rename_as('00000000-0000-0000-0000-000000000da2', 'Kit_One'), 'taken');
select pg_temp.expect('and it isn''t offered to them', pg_temp.count_as('00000000-0000-0000-0000-000000000da2',
  $q$select public.username_available('kit_one')::int$q$), 0);
select pg_temp.expect('nor to a new member', pg_temp.count_as('00000000-0000-0000-0000-000000000da3',
  $q$select public.username_available('kit_one')::int$q$), 0);
select pg_temp.expect('though its owner can have it back', pg_temp.count_as('00000000-0000-0000-0000-000000000da1',
  $q$select public.username_available('kit_one')::int$q$), 1);
select pg_temp.expect('a username in use is refused', pg_temp.rename_as('00000000-0000-0000-0000-000000000da1', 'LOU'), 'taken');
select pg_temp.expect('and one in the wrong shape', pg_temp.rename_as('00000000-0000-0000-0000-000000000da1', 'a b'), 'refused');
select pg_temp.expect('its owner takes it back', pg_temp.rename_as('00000000-0000-0000-0000-000000000da1', 'kit_one'), 'changed');
select pg_temp.expect('changing its capitals keeps no old one', pg_temp.rename_as('00000000-0000-0000-0000-000000000da1', 'KIT_one'), 'changed');
select pg_temp.expect('so only the name in between is kept',
  (select string_agg(username, ',') from private.former_usernames), 'kit_two');

update private.former_usernames set let_go_at = now() - interval '31 days';
select pg_temp.expect('after 30 days the link stops', pg_temp.opens('kit_two'), null::text);
select pg_temp.expect('and anyone can have it', pg_temp.rename_as('00000000-0000-0000-0000-000000000da2', 'kit_two'), 'changed');
select pg_temp.expect('a new account can''t take a username just let go', pg_temp.rows_as('00000000-0000-0000-0000-000000000da3',
  $q$insert into public.users (id, email, username, auth_user_id)
     select '00000000-0000-0000-0000-000000000db3', 'new@test.dev', 'lou', '00000000-0000-0000-0000-000000000da3'
     where public.username_available('lou')$q$), 0);

select pg_temp.rename_as('00000000-0000-0000-0000-000000000da1', 'kit_' || n) from generate_series(4, 5) n;
select pg_temp.expect('five changes are plenty for a day', pg_temp.rename_as('00000000-0000-0000-0000-000000000da1', 'kit_nine'), 'too many');

rollback;
