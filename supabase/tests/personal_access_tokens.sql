-- Run: psql "$DB_URL" -v ON_ERROR_STOP=1 -f supabase/tests/personal_access_tokens.sql
-- Everything runs in one transaction that is rolled back.
begin;

select set_config('request.jwt.claims', '{}', true);

insert into auth.users (id, aud, role, email) values
  ('00000000-0000-0000-0000-0000000000c1', 'authenticated', 'authenticated', 'owner@test.dev'),
  ('00000000-0000-0000-0000-0000000000c2', 'authenticated', 'authenticated', 'other@test.dev');

insert into public.users (id, email, username, auth_user_id) values
  ('00000000-0000-0000-0000-0000000000d1', 'owner@test.dev', 'owner', '00000000-0000-0000-0000-0000000000c1'),
  ('00000000-0000-0000-0000-0000000000d2', 'other@test.dev', 'other', '00000000-0000-0000-0000-0000000000c2');

insert into public.user_auth_links (auth_user_id, user_id, provider) values
  ('00000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-0000000000d1', 'email'),
  ('00000000-0000-0000-0000-0000000000c2', '00000000-0000-0000-0000-0000000000d2', 'email');

insert into public.personal_access_tokens (user_id, token_hash, label) values
  ('00000000-0000-0000-0000-0000000000d2', 'hash-of-others-token', 'Other');

-- 1. Anonymous callers (the web app's anon key) can do nothing with tokens
set local role anon;
do $$
begin
  begin
    perform 1 from public.personal_access_tokens;
    raise exception 'FAIL anon read tokens';
  exception when insufficient_privilege then raise notice 'PASS anon cannot read tokens';
  end;
  begin
    insert into public.personal_access_tokens (user_id, token_hash) values ('00000000-0000-0000-0000-0000000000d2', 'forged');
    raise exception 'FAIL anon created a token for another user';
  exception when insufficient_privilege then raise notice 'PASS anon cannot create tokens';
  end;
  begin
    delete from public.personal_access_tokens;
    raise exception 'FAIL anon deleted tokens';
  exception when insufficient_privilege then raise notice 'PASS anon cannot delete tokens';
  end;
end $$;
reset role;

-- 2. A signed-in owner manages only their own tokens
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000c1","role":"authenticated"}', true);
set local role authenticated;
do $$
declare n int;
begin
  insert into public.personal_access_tokens (user_id, token_hash, label)
  values ('00000000-0000-0000-0000-0000000000d1', 'hash-of-owners-token', 'Mine');
  if (select count(*) from public.personal_access_tokens) <> 1 then raise exception 'FAIL owner should see exactly their own token'; end if;
  raise notice 'PASS owner creates and lists only their own token';

  begin
    insert into public.personal_access_tokens (user_id, token_hash) values ('00000000-0000-0000-0000-0000000000d2', 'forged-for-other');
    raise exception 'FAIL owner created a token for another user';
  exception when insufficient_privilege then raise notice 'PASS owner cannot create a token for another user';
  end;

  delete from public.personal_access_tokens where token_hash = 'hash-of-others-token';
  get diagnostics n = row_count;
  if n <> 0 then raise exception 'FAIL owner revoked another user''s token'; end if;
  raise notice 'PASS owner cannot revoke another user''s token';

  delete from public.personal_access_tokens where token_hash = 'hash-of-owners-token';
  get diagnostics n = row_count;
  if n <> 1 then raise exception 'FAIL owner could not revoke their own token'; end if;
  raise notice 'PASS owner revokes their own token';
end $$;
reset role;

-- 3. The service role (Edge Functions) still reads and updates tokens
select set_config('request.jwt.claims', '{"role":"service_role"}', true);
set local role service_role;
do $$
begin
  update public.personal_access_tokens set last_used_at = now() where token_hash = 'hash-of-others-token';
  if not exists (select 1 from public.personal_access_tokens where token_hash = 'hash-of-others-token' and last_used_at is not null) then
    raise exception 'FAIL service role cannot update tokens';
  end if;
  raise notice 'PASS service role reads and updates tokens';
end $$;
reset role;

rollback;
