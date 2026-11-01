-- Run: psql "postgresql://postgres:postgres@127.0.0.1:54322/postgres" -v ON_ERROR_STOP=1 -f supabase/tests/clear_database_advisor_findings.sql
-- Everything runs in one transaction that is rolled back.
begin;

do $$
declare
  exposed text;
begin
  select string_agg(proname, ', ') into exposed from pg_proc
  where pronamespace = 'public'::regnamespace and prosecdef
    and (has_function_privilege('anon', oid, 'execute') or has_function_privilege('authenticated', oid, 'execute'));
  if exposed is not null then
    raise exception 'FAIL security-definer functions in public are still callable through the API: %', exposed;
  end if;
  if exists (
    select 1 from pg_proc
    where pronamespace = 'public'::regnamespace
      and proname in ('current_app_user_id', 'claim_account_by_email', 'redeem_invite', 'register_push_subscription', 'username_available')
      and prosecdef
  ) then
    raise exception 'FAIL an API wrapper still runs as its owner';
  end if;
  if (select extnamespace::regnamespace::text from pg_extension where extname = 'pg_net') <> 'extensions' then
    raise exception 'FAIL pg_net is not in the extensions schema';
  end if;
  if to_regprocedure('public.register_expo_push_token(text, text)') is not null then
    raise exception 'FAIL the retired Expo RPC is still there';
  end if;
  if not exists (select 1 from pg_constraint where conrelid = 'public.invite_attempts'::regclass and contype = 'p') then
    raise exception 'FAIL invite_attempts has no primary key';
  end if;
  if has_function_privilege('anon', 'private.has_redeemed_invite()', 'execute') then
    raise exception 'FAIL anon can check invite redemptions';
  end if;
  raise notice 'PASS advisor clean-up';
end $$;

insert into auth.users (id, aud, role, email) values
  ('00000000-0000-0000-0000-0000000003a1', 'authenticated', 'authenticated', 'wrap@test.dev');
insert into public.users (id, email, username, auth_user_id) values
  ('00000000-0000-0000-0000-0000000003b1', 'wrap@test.dev', 'wrapper', '00000000-0000-0000-0000-0000000003a1');
insert into public.user_auth_links (auth_user_id, user_id, provider) values
  ('00000000-0000-0000-0000-0000000003a1', '00000000-0000-0000-0000-0000000003b1', 'email');
insert into public.invite_redemptions (auth_user_id) values ('00000000-0000-0000-0000-0000000003a1');

do $$
declare
  me uuid;
  visible int;
begin
  perform set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000003a1","role":"authenticated"}', true);
  set local role authenticated;
  me := public.current_app_user_id();
  if me is distinct from '00000000-0000-0000-0000-0000000003b1' then
    raise exception 'FAIL the current_app_user_id wrapper returned %', me;
  end if;
  if public.username_available('wrapper') then
    raise exception 'FAIL the username_available wrapper missed a taken name';
  end if;
  begin
    select count(*) into visible from public.invite_redemptions;
  exception when insufficient_privilege then
    visible := 0;
  end;
  if visible <> 0 then
    raise exception 'FAIL a member can see invite redemptions';
  end if;
  reset role;
  raise notice 'PASS wrappers run as the caller and server-only tables stay hidden';
end $$;

rollback;
