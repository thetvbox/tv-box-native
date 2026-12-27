begin;
\ir support/helpers.sql

insert into auth.users (id, aud, role, email, email_confirmed_at) values
  ('00000000-0000-0000-0000-0000000008a1', 'authenticated', 'authenticated', 'pia@test.dev', now()),
  ('00000000-0000-0000-0000-0000000008a2', 'authenticated', 'authenticated', 'quin@test.dev', now()),
  ('00000000-0000-0000-0000-0000000008a3', 'authenticated', 'authenticated', 'old@test.dev', now());
insert into public.users (id, email, username, auth_user_id) values
  ('00000000-0000-0000-0000-0000000008b1', 'Pia@Test.dev', 'pia', '00000000-0000-0000-0000-0000000008a1'),
  ('00000000-0000-0000-0000-0000000008b3', 'old@test.dev', 'older', null);

select pg_temp.expect('nobody''s real email is in the members table',
  (select count(*)::int from public.users where email not like '%.invalid'), 0);
select pg_temp.expect('a member can''t read the private emails',
  pg_temp.count_as('00000000-0000-0000-0000-0000000008a1', 'select count(*) from private.member_emails'), -1);
select pg_temp.expect('a member can''t look an account up by email',
  pg_temp.count_as('00000000-0000-0000-0000-0000000008a1', $q$select count(public.account_for_email('old@test.dev'))$q$), -1);
select pg_temp.expect('a member can''t ask for another''s email',
  pg_temp.count_as('00000000-0000-0000-0000-0000000008a1', $q$select count(public.email_for_account('00000000-0000-0000-0000-0000000008b3'))$q$), -1);
select pg_temp.expect('nor see when someone last looked in, or which login is theirs',
  pg_temp.count_as('00000000-0000-0000-0000-0000000008a1', 'select count(notifications_seen_at) from public.users')
    + pg_temp.count_as('00000000-0000-0000-0000-0000000008a1', 'select count(auth_user_id) from public.users'), -2);
update public.users set is_open = true where username = 'older';
select pg_temp.expect('though they see the name of anyone open to them',
  pg_temp.count_as('00000000-0000-0000-0000-0000000008a1', 'select count(username) from public.users where username in (''pia'', ''older'')'), 2);
select pg_temp.expect('the server finds an account by its email, whatever the case',
  public.account_for_email(' PIA@test.dev'), '00000000-0000-0000-0000-0000000008b1'::uuid);
select pg_temp.expect('the server reads an account''s email', public.email_for_account('00000000-0000-0000-0000-0000000008b1'), 'pia@test.dev');

-- An older web account is still found, then claimed, by its login's verified email.
select pg_temp.expect('an older account is found by its login''s email', pg_temp.count_as('00000000-0000-0000-0000-0000000008a3',
  $q$select count(*) from public.users where id = public.current_app_user_id() and username = 'older'$q$), 1);
select pg_temp.expect('and claimed by it',
  pg_temp.count_as('00000000-0000-0000-0000-0000000008a3', 'select count(public.claim_account_by_email())'), 1);

-- A second account under an email in use is refused with a message that names the email, which the apps look for.
create or replace function pg_temp.join_twice() returns text language plpgsql as $$
begin
  perform set_config('request.jwt.claims', '{}', true);
  insert into public.users (email, username) values ('pia@test.dev', 'pia_two');
  return 'joined';
exception when unique_violation then return case when sqlerrm like '%email%' then 'email taken' else sqlerrm end;
end $$;
select pg_temp.expect('one account per email', pg_temp.join_twice(), 'email taken');

select pg_temp.expect('a new member sees their account made', pg_temp.rows_as('00000000-0000-0000-0000-0000000008a2',
  $q$insert into public.users (id, email, username, auth_user_id)
     values ('00000000-0000-0000-0000-0000000008b2', 'quin@test.dev', 'quin', '00000000-0000-0000-0000-0000000008a2')$q$), 1);
delete from public.users where id = '00000000-0000-0000-0000-0000000008b1';
select pg_temp.expect('deleting an account deletes its email', (select count(*)::int from private.member_emails where email = 'pia@test.dev'), 0);
set constraints all immediate;

rollback;
