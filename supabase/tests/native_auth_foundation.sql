-- Run: psql "postgresql://postgres:postgres@127.0.0.1:54322/postgres" -v ON_ERROR_STOP=1 -f supabase/tests/native_auth_foundation.sql
-- Everything runs in one transaction that is rolled back.
begin;

insert into auth.users (id, aud, role, email) values
  ('00000000-0000-0000-0000-0000000000a1', 'authenticated', 'authenticated', 'alice@test.dev'),
  ('00000000-0000-0000-0000-0000000000a2', 'authenticated', 'authenticated', 'bob@test.dev'),
  ('00000000-0000-0000-0000-0000000000a3', 'authenticated', 'authenticated', 'alice-relay@test.dev'),
  ('00000000-0000-0000-0000-0000000000a4', 'authenticated', 'authenticated', 'carol@test.dev');

insert into public.users (id, email, username, auth_user_id, full_name) values
  ('00000000-0000-0000-0000-0000000000b1', 'alice@test.dev', 'Alice', '00000000-0000-0000-0000-0000000000a1', 'Alice Anne Smith'),
  ('00000000-0000-0000-0000-0000000000b2', 'bob@test.dev', 'Bob', '00000000-0000-0000-0000-0000000000a2', null);

-- Legacy rows got linked by the migration backfill logic only for pre-existing data, so link test rows explicitly.
insert into public.user_auth_links (auth_user_id, user_id, provider) values
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000b1', 'email'),
  ('00000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000b2', 'email'),
  ('00000000-0000-0000-0000-0000000000a3', '00000000-0000-0000-0000-0000000000b1', 'apple');

-- 1. Backfill split of full_name (run the same expression the migration uses)
do $$
declare f text; l text;
begin
  select split_part(btrim(full_name), ' ', 1),
         nullif(btrim(substr(btrim(full_name), length(split_part(btrim(full_name), ' ', 1)) + 1)), '')
    into f, l from public.users where username = 'Alice';
  if f <> 'Alice' or l <> 'Anne Smith' then raise exception 'FAIL name split: % / %', f, l; end if;
  raise notice 'PASS name split';
end $$;

-- 2. username_available + case-insensitive uniqueness
do $$
begin
  if public.username_available('ALICE') then raise exception 'FAIL ALICE should be taken'; end if;
  if not public.username_available('new_name') then raise exception 'FAIL new_name should be free'; end if;
  if public.username_available('a!') then raise exception 'FAIL invalid pattern should be rejected'; end if;
  raise notice 'PASS username_available';
end $$;

-- 3. Usernames are unique ignoring case
do $$
begin
  begin
    insert into public.users (email, username) values ('dupe@test.dev', 'ALICE');
    raise exception 'FAIL case-insensitive duplicate username accepted';
  exception when unique_violation then raise notice 'PASS duplicate username (case-insensitive) rejected';
  end;
end $$;

-- 3b. Anon cannot read or create accounts, nor touch the private tables
set local role anon;

do $$
begin
  begin
    perform 1 from public.users;
    raise exception 'FAIL anon read users';
  exception when insufficient_privilege then raise notice 'PASS anon cannot read users';
  end;
  begin
    insert into public.users (email, username) values ('web@test.dev', 'webuser');
    raise exception 'FAIL anon created an account';
  exception when insufficient_privilege then raise notice 'PASS anon cannot create an account';
  end;
end $$;

do $$
begin
  begin
    perform 1 from public.user_private_profile;
    raise exception 'FAIL anon read user_private_profile';
  exception when insufficient_privilege then raise notice 'PASS anon blocked: user_private_profile';
  end;
  begin
    perform 1 from public.user_preferences;
    raise exception 'FAIL anon read user_preferences';
  exception when insufficient_privilege then raise notice 'PASS anon blocked: user_preferences';
  end;
  begin
    perform 1 from public.passkey_login_challenges;
    raise exception 'FAIL anon read passkey_login_challenges';
  exception when insufficient_privilege then raise notice 'PASS anon blocked: passkey_login_challenges';
  end;
  if not public.username_available('free_name') then raise exception 'FAIL anon cannot call username_available'; end if;
  raise notice 'PASS anon can call username_available';
end $$;

reset role;

-- 4. Alice (authenticated, email identity): owner access
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000a1","role":"authenticated"}', true);
set local role authenticated;

do $$
begin
  if public.current_app_user_id() <> '00000000-0000-0000-0000-0000000000b1' then
    raise exception 'FAIL current_app_user_id for alice';
  end if;
  insert into public.user_private_profile (user_id, date_of_birth) values ('00000000-0000-0000-0000-0000000000b1', '1990-01-01');
  insert into public.user_preferences (user_id, genre_ids) values ('00000000-0000-0000-0000-0000000000b1', '{18,35}');
  if (select count(*) from public.user_private_profile) <> 1 then raise exception 'FAIL owner cannot read own DOB'; end if;
  raise notice 'PASS owner reads and writes own private rows';
end $$;

do $$
begin
  begin
    insert into public.user_private_profile (user_id, date_of_birth) values ('00000000-0000-0000-0000-0000000000b2', '1991-01-01');
    raise exception 'FAIL alice wrote bob''s DOB';
  exception when insufficient_privilege then raise notice 'PASS cannot write another user''s private profile';
  end;
end $$;

reset role;

-- 5. Bob cannot see Alice's private rows or edit her users row
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000a2","role":"authenticated"}', true);
set local role authenticated;

do $$
declare n int;
begin
  if (select count(*) from public.user_private_profile) <> 0 then raise exception 'FAIL bob can see alice DOB'; end if;
  if (select count(*) from public.user_preferences) <> 0 then raise exception 'FAIL bob can see alice preferences'; end if;
  update public.users set first_name = 'Hacked' where id = '00000000-0000-0000-0000-0000000000b1';
  get diagnostics n = row_count;
  if n <> 0 then raise exception 'FAIL bob updated alice''s users row'; end if;
  raise notice 'PASS other users are isolated';
end $$;

reset role;

-- 6. Alice's Apple-relay identity (a3) is linked, so it can update her row
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000a3","role":"authenticated"}', true);
set local role authenticated;

do $$
declare n int;
begin
  update public.users set first_name = 'Alice', last_name = 'Smith' where id = '00000000-0000-0000-0000-0000000000b1';
  get diagnostics n = row_count;
  if n <> 1 then raise exception 'FAIL linked identity cannot update the account'; end if;
  raise notice 'PASS linked identity updates the account';
end $$;

reset role;

-- 7. Trigger links a new signed-in user's own row, and only their own
insert into public.invite_redemptions (auth_user_id) values ('00000000-0000-0000-0000-0000000000a4');
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000a4","role":"authenticated"}', true);
set local role authenticated;
insert into public.users (id, email, username, auth_user_id)
values ('00000000-0000-0000-0000-0000000000b4', 'carol@test.dev', 'carol', '00000000-0000-0000-0000-0000000000a4');
reset role;

do $$
begin
  if not exists (select 1 from public.user_auth_links
                 where auth_user_id = '00000000-0000-0000-0000-0000000000a4'
                   and user_id = '00000000-0000-0000-0000-0000000000b4') then
    raise exception 'FAIL trigger did not link carol';
  end if;
  raise notice 'PASS trigger links own auth identity';
end $$;

-- 7b. claim_account_by_email links a verified-email identity once, and refuses unverified ones
select set_config('request.jwt.claims', '{}', true);
insert into auth.users (id, aud, role, email, email_confirmed_at) values
  ('00000000-0000-0000-0000-0000000000a5', 'authenticated', 'authenticated', 'claimme@test.dev', now()),
  ('00000000-0000-0000-0000-0000000000a6', 'authenticated', 'authenticated', 'unverified@test.dev', null);
insert into public.users (id, email, username) values
  ('00000000-0000-0000-0000-0000000000b5', 'ClaimMe@test.dev', 'claimme'),
  ('00000000-0000-0000-0000-0000000000b6', 'Unverified@test.dev', 'unverified');

select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000a5","role":"authenticated"}', true);
set local role authenticated;
do $$
begin
  if public.claim_account_by_email() <> '00000000-0000-0000-0000-0000000000b5' then
    raise exception 'FAIL verified email did not claim the matching account';
  end if;
  if public.claim_account_by_email() <> '00000000-0000-0000-0000-0000000000b5' then
    raise exception 'FAIL second claim should be idempotent';
  end if;
  raise notice 'PASS claim_account_by_email (verified)';
end $$;
reset role;

select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000a6","role":"authenticated"}', true);
set local role authenticated;
do $$
begin
  if public.claim_account_by_email() is not null then
    raise exception 'FAIL unverified email must not claim an account';
  end if;
  raise notice 'PASS claim_account_by_email (unverified refused)';
end $$;
reset role;

-- 7c. Identity columns are immutable for API clients, and one login cannot be pre-bound to another person's email
select set_config('request.jwt.claims', '{}', true);
insert into auth.users (id, aud, role, email, email_confirmed_at) values
  ('00000000-0000-0000-0000-0000000000a7', 'authenticated', 'authenticated', 'attacker@test.dev', now()),
  ('00000000-0000-0000-0000-0000000000a8', 'authenticated', 'authenticated', 'victim@test.dev', now());

select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000a1","role":"authenticated"}', true);
set local role authenticated;
do $$
begin
  begin
    update public.users set email = 'victim@test.dev' where id = '00000000-0000-0000-0000-0000000000b1';
    raise exception 'FAIL email change accepted';
  exception when insufficient_privilege then raise notice 'PASS email change blocked';
  end;
  begin
    update public.users set auth_user_id = '00000000-0000-0000-0000-0000000000a2' where id = '00000000-0000-0000-0000-0000000000b1';
    raise exception 'FAIL auth_user_id re-pointing accepted';
  exception when insufficient_privilege then raise notice 'PASS auth_user_id re-pointing blocked';
  end;
  begin
    insert into public.users (email, username, auth_user_id)
    values ('other@test.dev', 'other', '00000000-0000-0000-0000-0000000000a2');
    raise exception 'FAIL insert bound to another login accepted';
  exception when insufficient_privilege then raise notice 'PASS insert bound to another login blocked';
  end;
end $$;
reset role;

insert into public.invite_redemptions (auth_user_id) values ('00000000-0000-0000-0000-0000000000a7');
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000a7","role":"authenticated"}', true);
set local role authenticated;
do $$
begin
  begin
    insert into public.users (id, email, username, auth_user_id)
    values ('00000000-0000-0000-0000-0000000000b7', 'victim@test.dev', 'squatter', '00000000-0000-0000-0000-0000000000a7');
    raise exception 'FAIL an account under another person''s email was accepted';
  exception when insufficient_privilege then raise notice 'PASS an account under another person''s email is refused';
  end;
end $$;
reset role;

-- An account bound to the wrong login before that rule existed, as old data may hold.
select set_config('request.jwt.claims', '{}', true);
insert into public.users (id, email, username, auth_user_id)
values ('00000000-0000-0000-0000-0000000000b7', 'victim@test.dev', 'squatter', '00000000-0000-0000-0000-0000000000a7');
insert into public.user_auth_links (auth_user_id, user_id, provider)
values ('00000000-0000-0000-0000-0000000000a7', '00000000-0000-0000-0000-0000000000b7', 'legacy');

select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000a8","role":"authenticated"}', true);
set local role authenticated;
do $$
begin
  if public.claim_account_by_email() is not null then
    raise exception 'FAIL victim claimed an account already bound to another login';
  end if;
  raise notice 'PASS claim refused when another login is already bound';
end $$;
reset role;

select set_config('request.jwt.claims', '{}', true);
do $$
begin
  begin
    insert into public.users (email, username) values ('ALICE@test.dev', 'alice_two');
    raise exception 'FAIL case-insensitive duplicate email accepted';
  exception when unique_violation then raise notice 'PASS duplicate email (case-insensitive) rejected';
  end;
end $$;
reset role;

-- 8. Avatars bucket exists and is public
do $$
begin
  if not exists (select 1 from storage.buckets where id = 'avatars' and public) then
    raise exception 'FAIL avatars bucket missing or private';
  end if;
  raise notice 'PASS avatars bucket';
end $$;

-- 9. Each member uploads and replaces avatars only inside their own folder
insert into auth.users (id, aud, role, email) values
  ('00000000-0000-0000-0000-0000000002a1', 'authenticated', 'authenticated', 'avatar-owner@test.dev');
insert into public.users (id, email, username) values
  ('00000000-0000-0000-0000-0000000002b1', 'avatar-owner@test.dev', 'avatar_owner');
insert into public.user_auth_links (auth_user_id, user_id, provider) values
  ('00000000-0000-0000-0000-0000000002a1', '00000000-0000-0000-0000-0000000002b1', 'email');
insert into storage.objects (bucket_id, name) values ('avatars', 'someone-else/photo.jpg');

select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000002a1","role":"authenticated"}', true);
set local role authenticated;
do $$
declare n int;
begin
  insert into storage.objects (bucket_id, name) values ('avatars', '00000000-0000-0000-0000-0000000002b1/photo.jpg');
  raise notice 'PASS owner uploads into their own folder';

  begin
    insert into storage.objects (bucket_id, name) values ('avatars', 'someone-else/forged.jpg');
    raise exception 'FAIL owner uploaded into another folder';
  exception when insufficient_privilege then raise notice 'PASS owner cannot upload into another folder';
  end;

  update storage.objects set name = name where bucket_id = 'avatars' and name = 'someone-else/photo.jpg';
  get diagnostics n = row_count;
  if n <> 0 then raise exception 'FAIL owner changed another member''s avatar'; end if;
  raise notice 'PASS owner cannot change another member''s avatar';

  update storage.objects set name = name where bucket_id = 'avatars' and name = '00000000-0000-0000-0000-0000000002b1/photo.jpg';
  get diagnostics n = row_count;
  if n <> 1 then raise exception 'FAIL owner could not replace their own avatar'; end if;
  raise notice 'PASS owner replaces their own avatar';
end $$;
reset role;

-- 10. A notification queues a push request carrying only its id, once, and only when the Vault holds the push URL
do $$
declare
  before_count bigint;
  queued record;
begin
  delete from vault.secrets where name = 'send_push_url';
  select count(*) into before_count from net.http_request_queue;
  insert into public.notifications (user_id, actor_id, actor_username, type)
  values ('00000000-0000-0000-0000-0000000002b1', '00000000-0000-0000-0000-0000000002b1', 'avatar_owner', 'follow');
  if (select count(*) from net.http_request_queue) <> before_count then
    raise exception 'FAIL a push request was queued without a configured URL';
  end if;
  raise notice 'PASS no push request without a configured URL';

  perform vault.create_secret('https://push.test/functions/v1/send-push', 'send_push_url');
  insert into public.notifications (id, user_id, actor_id, actor_username, type)
  values ('00000000-0000-0000-0000-0000000002c1', '00000000-0000-0000-0000-0000000002b1', '00000000-0000-0000-0000-0000000002b1', 'avatar_owner', 'follow');
  select * into queued from net.http_request_queue order by id desc limit 1;
  if queued.url <> 'https://push.test/functions/v1/send-push'
     or convert_from(queued.body, 'utf8')::jsonb <> jsonb_build_object('id', '00000000-0000-0000-0000-0000000002c1')
     or queued.headers ? 'Authorization' then
    raise exception 'FAIL the push request should carry only the id, to the configured URL, without a key';
  end if;
  raise notice 'PASS the push request carries only the notification id';

  select count(*) into before_count from net.http_request_queue;
  insert into public.notifications (user_id, actor_id, actor_username, type, pushed_at)
  values ('00000000-0000-0000-0000-0000000002b1', '00000000-0000-0000-0000-0000000002b1', 'avatar_owner', 'follow', now());
  if (select count(*) from net.http_request_queue) <> before_count then
    raise exception 'FAIL a notification restored after being pushed was pushed again';
  end if;
  raise notice 'PASS a restored notification is not pushed twice';
end $$;

rollback;
