-- Run: psql "postgresql://postgres:postgres@127.0.0.1:54322/postgres" -v ON_ERROR_STOP=1 -f supabase/tests/account_email_matches_login.sql
-- Everything runs in one transaction that is rolled back.
begin;

insert into auth.users (id, aud, role, email, email_confirmed_at) values
  ('00000000-0000-0000-0000-0000000003a1', 'authenticated', 'authenticated', 'Gil@Test.dev', now());
insert into public.invite_redemptions (auth_user_id) values ('00000000-0000-0000-0000-0000000003a1');

-- Inserts a users row as the login, returning 1 when it lands and -1 when it's refused.
create or replace function pg_temp.insert_as(address text) returns int language plpgsql as $$
declare n int;
begin
  perform set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000003a1","role":"authenticated"}', true);
  set local role authenticated;
  begin
    insert into public.users (id, email, username, auth_user_id)
      values (gen_random_uuid(), address, 'gil', '00000000-0000-0000-0000-0000000003a1');
    get diagnostics n = row_count;
  exception when insufficient_privilege then n := -1;
  end;
  reset role;
  return n;
end $$;

do $$
begin
  if pg_temp.insert_as('someone-else@test.dev') <> -1 then
    raise exception 'FAIL an account was created under another email';
  end if;
  if pg_temp.insert_as('gil@test.dev') <> 1 then
    raise exception 'FAIL the login''s own email, in another case, was refused';
  end if;
  raise notice 'PASS a new account must carry its login''s email';
end $$;

rollback;
