-- Additive pieces the apps need before the lockdown: account resolution, invites, push registration, and push claiming.

create or replace function public.current_app_user_id()
returns uuid
language sql
stable
security definer
set search_path = public, auth
as $$
  select coalesce(
    (select user_id from public.user_auth_links where auth_user_id = auth.uid() limit 1),
    (select id from public.users where auth_user_id = auth.uid() limit 1),
    (
      select u.id
      from auth.users a
      join public.users u on lower(u.email) = lower(a.email)
      where a.id = auth.uid()
        and a.email_confirmed_at is not null
        and u.auth_user_id is null
        and not exists (select 1 from public.user_auth_links l where l.user_id = u.id)
      limit 1
    )
  )
$$;

-- Invites: a login must redeem the invite code (kept in the Vault as invite_code) before it can create an account.
create table if not exists public.invite_redemptions (
  auth_user_id uuid primary key references auth.users (id) on delete cascade,
  redeemed_at timestamptz not null default now()
);
alter table public.invite_redemptions enable row level security;
revoke all on public.invite_redemptions from anon, authenticated;

create table if not exists public.invite_attempts (
  auth_user_id uuid not null references auth.users (id) on delete cascade,
  attempted_at timestamptz not null default now()
);
create index if not exists invite_attempts_auth_user_idx on public.invite_attempts (auth_user_id, attempted_at);
alter table public.invite_attempts enable row level security;
revoke all on public.invite_attempts from anon, authenticated;

-- Checks the code for the signed-in login and remembers a match; five wrong tries an hour per login.
create or replace function public.redeem_invite(code text)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  expected text;
begin
  if auth.uid() is null then
    return false;
  end if;
  if exists (select 1 from public.invite_redemptions where auth_user_id = auth.uid()) then
    return true;
  end if;
  if (select count(*) from public.invite_attempts where auth_user_id = auth.uid() and attempted_at > now() - interval '1 hour') >= 5 then
    raise exception 'Too many invite code attempts. Try again in an hour.' using errcode = 'P0001';
  end if;
  insert into public.invite_attempts (auth_user_id) values (auth.uid());
  select decrypted_secret into expected from vault.decrypted_secrets where name = 'invite_code';
  if expected is null or code is null or trim(code) <> expected then
    return false;
  end if;
  insert into public.invite_redemptions (auth_user_id) values (auth.uid()) on conflict do nothing;
  return true;
end;
$$;
revoke all on function public.redeem_invite(text) from public, anon;
grant execute on function public.redeem_invite(text) to authenticated;

-- Whether the signed-in login has redeemed an invite.
create or replace function public.has_redeemed_invite()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (select 1 from public.invite_redemptions where auth_user_id = auth.uid())
$$;
revoke all on function public.has_redeemed_invite() from public;
grant execute on function public.has_redeemed_invite() to anon, authenticated;

-- Refuses a new account from the API unless its login redeemed an invite; Edge Functions and admins are unaffected.
create or replace function public.require_invite_for_new_account()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if current_user in ('anon', 'authenticated') and not public.has_redeemed_invite() then
    raise exception 'An invite code is needed to create an account.' using errcode = '42501';
  end if;
  return new;
end;
$$;
-- Saves a browser's push subscription for the signed-in member, taking it over from whoever had that browser before.
create or replace function public.register_push_subscription(p_endpoint text, p_p256dh text, p_auth text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  me uuid := public.current_app_user_id();
begin
  if me is null then
    raise exception 'Sign in to turn on notifications.' using errcode = '42501';
  end if;
  insert into public.push_subscriptions (user_id, endpoint, p256dh, auth)
  values (me, p_endpoint, p_p256dh, p_auth)
  on conflict (endpoint) do update set user_id = excluded.user_id, p256dh = excluded.p256dh, auth = excluded.auth;
end;
$$;
revoke all on function public.register_push_subscription(text, text, text) from public, anon;
grant execute on function public.register_push_subscription(text, text, text) to authenticated;

-- Saves a phone's Expo push token for the signed-in member, taking it over from whoever had that phone before.
create or replace function public.register_expo_push_token(p_token text, p_platform text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  me uuid := public.current_app_user_id();
begin
  if me is null then
    raise exception 'Sign in to turn on notifications.' using errcode = '42501';
  end if;
  insert into public.expo_push_tokens (user_id, token, platform)
  values (me, p_token, p_platform)
  on conflict (token) do update set user_id = excluded.user_id, platform = excluded.platform, last_used_at = now();
end;
$$;
revoke all on function public.register_expo_push_token(text, text) from public, anon;
grant execute on function public.register_expo_push_token(text, text) to authenticated;

alter table public.notifications add column if not exists pushed_at timestamptz;
