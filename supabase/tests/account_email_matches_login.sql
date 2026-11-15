begin;

insert into auth.users (id, aud, role, email, email_confirmed_at) values
  ('00000000-0000-0000-0000-0000000003a1', 'authenticated', 'authenticated', 'Gil@Test.dev', now());
insert into public.invite_redemptions (auth_user_id) values ('00000000-0000-0000-0000-0000000003a1');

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

-- Once made, an account keeps its email and its login: a member can't change either, nor make one for another login.
create or replace function pg_temp.change_as(statement text) returns int language plpgsql as $$
declare n int;
begin
  perform set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000003a1","role":"authenticated"}', true);
  set local role authenticated;
  begin
    execute statement;
    get diagnostics n = row_count;
  exception when insufficient_privilege then n := -1;
  end;
  reset role;
  return n;
end $$;

insert into auth.users (id, aud, role, email, email_confirmed_at) values
  ('00000000-0000-0000-0000-0000000003a2', 'authenticated', 'authenticated', 'hal@test.dev', now());

do $$
begin
  if pg_temp.change_as($q$update public.users set email = 'gil@elsewhere.dev' where username = 'gil'$q$) <> -1 then
    raise exception 'FAIL a member changed their account''s email';
  end if;
  if pg_temp.change_as(
    $q$update public.users set auth_user_id = '00000000-0000-0000-0000-0000000003a2' where username = 'gil'$q$
  ) <> -1 then
    raise exception 'FAIL a member moved their account to another login';
  end if;
  if pg_temp.change_as($q$update public.users set first_name = 'Gil' where username = 'gil'$q$) <> 1 then
    raise exception 'FAIL a member could not change their own name';
  end if;
  if pg_temp.change_as(
    $q$insert into public.users (id, email, username, auth_user_id)
       values (gen_random_uuid(), 'gil@test.dev', 'gil2', '00000000-0000-0000-0000-0000000003a2')$q$
  ) <> -1 then
    raise exception 'FAIL a member made an account for another login';
  end if;
  raise notice 'PASS an account''s email and login can''t be changed by its member';
end $$;

rollback;
