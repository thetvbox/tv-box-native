begin;

do $$
begin
  if not (select relrowsecurity from pg_class where oid = 'public.apns_devices'::regclass) then
    raise exception 'FAIL apns_devices has no row level security';
  end if;
  if has_table_privilege('anon', 'public.apns_devices', 'select') then
    raise exception 'FAIL anon can read APNs devices';
  end if;
  if has_function_privilege('anon', 'public.register_apns_device(text, text)', 'execute') then
    raise exception 'FAIL anon can register an APNs device';
  end if;
  if (select prosecdef from pg_proc where oid = 'public.register_apns_device(text, text)'::regprocedure) then
    raise exception 'FAIL the register_apns_device wrapper runs as its owner';
  end if;
  if has_function_privilege('authenticated', 'public.send_apns_on_notification()', 'execute') then
    raise exception 'FAIL members can call the APNs trigger function';
  end if;
  if not exists (select 1 from pg_trigger where tgname = 'trg_send_apns_on_notification' and tgrelid = 'public.notifications'::regclass) then
    raise exception 'FAIL the APNs trigger is missing';
  end if;
  raise notice 'PASS APNs schema';
end $$;

insert into auth.users (id, aud, role, email) values
  ('00000000-0000-0000-0000-0000000004a1', 'authenticated', 'authenticated', 'apns-one@test.dev'),
  ('00000000-0000-0000-0000-0000000004a2', 'authenticated', 'authenticated', 'apns-two@test.dev');
insert into public.users (id, email, username, auth_user_id) values
  ('00000000-0000-0000-0000-0000000004b1', 'apns-one@test.dev', 'apnsone', '00000000-0000-0000-0000-0000000004a1'),
  ('00000000-0000-0000-0000-0000000004b2', 'apns-two@test.dev', 'apnstwo', '00000000-0000-0000-0000-0000000004a2');
insert into public.user_auth_links (auth_user_id, user_id, provider) values
  ('00000000-0000-0000-0000-0000000004a1', '00000000-0000-0000-0000-0000000004b1', 'email'),
  ('00000000-0000-0000-0000-0000000004a2', '00000000-0000-0000-0000-0000000004b2', 'email');

do $$
declare
  token text := repeat('ab', 32);
  owner uuid;
  visible int;
begin
  perform set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000004a1","role":"authenticated"}', true);
  set local role authenticated;
  perform public.register_apns_device(upper(token), 'sandbox');
  select count(*) into visible from public.apns_devices;
  if visible <> 1 then
    raise exception 'FAIL the owner sees % devices after registering', visible;
  end if;

  perform set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000004a2","role":"authenticated"}', true);
  perform public.register_apns_device(token, 'production');
  select count(*) into visible from public.apns_devices;
  if visible <> 1 then
    raise exception 'FAIL a shared phone did not move to its new owner';
  end if;

  perform set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000004a1","role":"authenticated"}', true);
  select count(*) into visible from public.apns_devices;
  if visible <> 0 then
    raise exception 'FAIL the previous owner still sees the phone';
  end if;
  delete from public.apns_devices where apns_devices.token = repeat('ab', 32);

  perform set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000004a2","role":"authenticated"}', true);
  select count(*) into visible from public.apns_devices;
  if visible <> 1 then
    raise exception 'FAIL someone else removed the owner''s phone';
  end if;
  delete from public.apns_devices where apns_devices.token = repeat('ab', 32);
  select count(*) into visible from public.apns_devices;
  if visible <> 0 then
    raise exception 'FAIL the owner could not remove their phone';
  end if;

  begin
    perform public.register_apns_device('not-a-token', 'sandbox');
    raise exception 'FAIL a malformed token was saved';
  exception when check_violation then
    null;
  end;

  perform set_config('request.jwt.claims', '{"role":"authenticated"}', true);
  begin
    perform public.register_apns_device(token, 'sandbox');
    raise exception 'FAIL a caller without an account registered a phone';
  exception when insufficient_privilege then
    null;
  end;
  reset role;

  select user_id into owner from public.apns_devices where apns_devices.token = repeat('ab', 32);
  if owner is not null then
    raise exception 'FAIL the removed phone is still registered';
  end if;
  raise notice 'PASS APNs device registration is owner-only and moves shared phones';
end $$;

do $$
declare
  pushed timestamptz;
begin
  insert into public.apns_devices (token, user_id, environment)
  values (repeat('cd', 32), '00000000-0000-0000-0000-0000000004b1', 'sandbox');
  insert into public.notifications (user_id, actor_id, actor_username, type)
  values ('00000000-0000-0000-0000-0000000004b1', '00000000-0000-0000-0000-0000000004b2', 'apnstwo', 'follow')
  returning apns_pushed_at into pushed;
  if pushed is not null then
    raise exception 'FAIL a new notification starts out claimed';
  end if;
  raise notice 'PASS a notification inserts cleanly without send_apns_url';
end $$;

-- With the Edge Functions' URLs in the Vault, a new notification queues a request carrying only its id to the web push
-- function, and to send-apns when the recipient has an iPhone; one already pushed queues nothing.
delete from vault.secrets where name in ('send_apns_url', 'send_push_url');
select vault.create_secret('https://push.test/send-apns', 'send_apns_url');
select vault.create_secret('https://push.test/send-push', 'send_push_url');

create or replace function pg_temp.queued(address text, notification uuid) returns int language sql as $$
  select count(*)::int from net.http_request_queue
  where url = address and convert_from(body, 'UTF8')::jsonb ->> 'id' = notification::text
$$;

do $$
declare
  to_iphone uuid;
  to_web uuid;
  already uuid;
begin
  insert into public.notifications (user_id, actor_id, actor_username, type)
  values ('00000000-0000-0000-0000-0000000004b1', '00000000-0000-0000-0000-0000000004b2', 'apnstwo', 'follow')
  returning id into to_iphone;
  if pg_temp.queued('https://push.test/send-apns', to_iphone) <> 1 or pg_temp.queued('https://push.test/send-push', to_iphone) <> 1 then
    raise exception 'FAIL a notification for a member with an iPhone was not sent to both push functions once';
  end if;

  insert into public.notifications (user_id, actor_id, actor_username, type)
  values ('00000000-0000-0000-0000-0000000004b2', '00000000-0000-0000-0000-0000000004b1', 'apnsone', 'follow')
  returning id into to_web;
  if pg_temp.queued('https://push.test/send-apns', to_web) <> 0 or pg_temp.queued('https://push.test/send-push', to_web) <> 1 then
    raise exception 'FAIL a notification for a member without an iPhone went to send-apns or missed web push';
  end if;

  insert into public.notifications (user_id, actor_id, actor_username, type, apns_pushed_at, pushed_at)
  values ('00000000-0000-0000-0000-0000000004b1', '00000000-0000-0000-0000-0000000004b2', 'apnstwo', 'follow', now(), now())
  returning id into already;
  if pg_temp.queued('https://push.test/send-apns', already) + pg_temp.queued('https://push.test/send-push', already) <> 0 then
    raise exception 'FAIL a notification already pushed was sent again';
  end if;
  raise notice 'PASS new notifications go to the push functions in the Vault, once and only where they can arrive';
end $$;

rollback;
