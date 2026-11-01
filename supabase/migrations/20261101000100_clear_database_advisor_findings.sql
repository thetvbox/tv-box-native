-- Clears the database advisor's findings: security-definer functions move out of the API schema, pg_net leaves public, server-only tables say so, and redundant indexes go.

-- pg_net can't be moved, so it is recreated in extensions; net.http_post keeps its name.
drop extension if exists pg_net;
create extension pg_net with schema extensions;

-- The retired Expo app's push registration.
drop function if exists public.register_expo_push_token(text, text);

-- Definer functions live in private, which the API doesn't serve; policies and triggers follow them there.
create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to anon, authenticated, service_role;

alter function public.current_app_user_id() set schema private;
alter function public.claim_account_by_email() set schema private;
alter function public.has_redeemed_invite() set schema private;
alter function public.redeem_invite(text) set schema private;
alter function public.register_push_subscription(text, text, text) set schema private;
alter function public.username_available(text) set schema private;
revoke all on function private.current_app_user_id() from public, anon;
revoke all on function private.claim_account_by_email() from public, anon;
revoke all on function private.has_redeemed_invite() from public, anon;
revoke all on function private.redeem_invite(text) from public, anon;
revoke all on function private.register_push_subscription(text, text, text) from public, anon;
revoke all on function private.username_available(text) from public;
grant execute on function private.current_app_user_id() to authenticated, service_role;
grant execute on function private.claim_account_by_email() to authenticated, service_role;
grant execute on function private.has_redeemed_invite() to authenticated, service_role;
grant execute on function private.redeem_invite(text) to authenticated, service_role;
grant execute on function private.register_push_subscription(text, text, text) to authenticated, service_role;
grant execute on function private.username_available(text) to anon, authenticated, service_role;

-- Trigger functions run as their owner and are never called through the API.
revoke all on function public.notify_on_follow() from public, anon, authenticated;
revoke all on function public.notify_on_show_rating() from public, anon, authenticated;
revoke all on function public.notify_on_show_finished() from public, anon, authenticated;
revoke all on function public.send_push_on_notification() from public, anon, authenticated;
revoke all on function public.sync_user_auth_link() from public, anon, authenticated;

create or replace function public.require_invite_for_new_account()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if current_user in ('anon', 'authenticated') and not private.has_redeemed_invite() then
    raise exception 'An invite code is needed to create an account.' using errcode = '42501';
  end if;
  return new;
end;
$$;

-- The functions the apps call keep their API names as plain wrappers that run as the caller.
create or replace function public.current_app_user_id()
returns uuid
language sql
stable
set search_path = ''
as $$ select private.current_app_user_id() $$;

create or replace function public.claim_account_by_email()
returns uuid
language sql
set search_path = ''
as $$ select private.claim_account_by_email() $$;

create or replace function public.redeem_invite(code text)
returns boolean
language sql
set search_path = ''
as $$ select private.redeem_invite(code) $$;

create or replace function public.register_push_subscription(p_endpoint text, p_p256dh text, p_auth text)
returns void
language sql
set search_path = ''
as $$ select private.register_push_subscription(p_endpoint, p_p256dh, p_auth) $$;

create or replace function public.username_available(candidate text)
returns boolean
language sql
stable
set search_path = ''
as $$ select private.username_available(candidate) $$;

revoke all on function public.current_app_user_id() from public, anon;
revoke all on function public.claim_account_by_email() from public, anon;
revoke all on function public.redeem_invite(text) from public, anon;
revoke all on function public.register_push_subscription(text, text, text) from public, anon;
revoke all on function public.username_available(text) from public;
grant execute on function public.current_app_user_id() to authenticated, service_role;
grant execute on function public.claim_account_by_email() to authenticated, service_role;
grant execute on function public.redeem_invite(text) to authenticated, service_role;
grant execute on function public.register_push_subscription(text, text, text) to authenticated, service_role;
grant execute on function public.username_available(text) to anon, authenticated, service_role;

-- Tables only the Edge Functions (service role) touch.
do $$
declare
  t text;
begin
  foreach t in array array[
    'invite_attempts', 'invite_redemptions', 'passkey_login_challenges', 'webauthn_challenges', 'webauthn_credentials'
  ] loop
    execute format('drop policy if exists "Only the server uses %1$s" on public.%1$I', t);
    execute format(
      'create policy "Only the server uses %1$s" on public.%1$I for all to anon, authenticated using (false) with check (false)', t);
  end loop;
end $$;

-- invite_attempts gets a primary key that also serves the hourly attempt count.
alter table public.invite_attempts alter column attempted_at set default clock_timestamp();
alter table public.invite_attempts add primary key (auth_user_id, attempted_at);
drop index if exists public.invite_attempts_auth_user_idx;

-- Owner-only policies evaluate the caller once per query.
drop policy if exists "Owners revoke their personal access tokens" on public.personal_access_tokens;
drop policy if exists "Owners create their personal access tokens" on public.personal_access_tokens;
drop policy if exists "Owners read their personal access tokens" on public.personal_access_tokens;
create policy "Owners revoke their personal access tokens" on public.personal_access_tokens for delete to authenticated
  using (user_id = (select private.current_app_user_id()));
create policy "Owners create their personal access tokens" on public.personal_access_tokens for insert to authenticated
  with check (user_id = (select private.current_app_user_id()));
create policy "Owners read their personal access tokens" on public.personal_access_tokens for select to authenticated
  using (user_id = (select private.current_app_user_id()));

drop policy if exists "Owner manages preferences" on public.user_preferences;
create policy "Owner manages preferences" on public.user_preferences for all to authenticated
  using (user_id = (select private.current_app_user_id())) with check (user_id = (select private.current_app_user_id()));

drop policy if exists "Owner manages private profile" on public.user_private_profile;
create policy "Owner manages private profile" on public.user_private_profile for all to authenticated
  using (user_id = (select private.current_app_user_id())) with check (user_id = (select private.current_app_user_id()));

drop policy if exists "Linked users can update their own row" on public.users;
create policy "Linked users can update their own row" on public.users for update to authenticated
  using (id = (select private.current_app_user_id())) with check (id = (select private.current_app_user_id()));

-- users_auth_user_id_key already indexes this column.
drop index if exists public.users_auth_user_id_idx;
