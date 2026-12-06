begin;

-- A signed-in login with no invite makes its own account, and still can't make one for another login.
insert into auth.users (id, aud, role, email, email_confirmed_at) values
  ('00000000-0000-0000-0000-0000000006a1', 'authenticated', 'authenticated', 'nia@test.dev', now()),
  ('00000000-0000-0000-0000-0000000006a2', 'authenticated', 'authenticated', 'oto@test.dev', now());

create or replace function pg_temp.create_as(login uuid) returns int language plpgsql as $$
declare n int;
begin
  perform set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000006a1","role":"authenticated"}', true);
  set local role authenticated;
  begin
    insert into public.users (id, email, username, auth_user_id) values (gen_random_uuid(), 'nia@test.dev', 'nia', login);
    get diagnostics n = row_count;
  exception when insufficient_privilege then n := -1;
  end;
  reset role;
  return n;
end $$;

do $$
begin
  if pg_temp.create_as('00000000-0000-0000-0000-0000000006a2') <> -1 then
    raise exception 'FAIL a login made an account for another login';
  end if;
  if pg_temp.create_as('00000000-0000-0000-0000-0000000006a1') <> 1 then
    raise exception 'FAIL a login without an invite could not make its own account';
  end if;
  if exists (select 1 from pg_trigger where tgname = 'trg_require_invite_for_new_account') then
    raise exception 'FAIL new accounts still need an invite';
  end if;
  if exists (select 1 from pg_proc where proname in ('redeem_invite', 'has_redeemed_invite', 'require_invite_for_new_account'))
    or to_regclass('public.invite_redemptions') is not null or to_regclass('public.invite_attempts') is not null
    or exists (select 1 from vault.secrets where name = 'invite_code') then
    raise exception 'FAIL something the invite code used is still there';
  end if;
  raise notice 'PASS new accounts need no invite, and nothing of the invite code is left';
end $$;

rollback;
