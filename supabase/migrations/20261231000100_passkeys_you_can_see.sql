-- A member can see and take away their own passkeys, which only the server could read, and see what else signs them in.

-- Which app keeps the passkey, such as Apple Passwords or 1Password; unknown for those made before this.
alter table public.webauthn_credentials add column aaguid uuid;

create or replace function private.my_passkeys()
returns table (id uuid, credential_id text, aaguid uuid, created_at timestamptz, last_used_at timestamptz, is_synced boolean)
language sql
stable
security definer
set search_path = ''
as $$
  select c.id, c.credential_id, c.aaguid, c.created_at, c.last_used_at, c.backed_up
  from public.webauthn_credentials c
  where c.user_id = (select private.current_app_user_id())
  order by c.created_at
$$;

-- Every account has an email or Apple behind it too, so taking the last passkey away never locks anyone out.
create or replace function private.remove_passkey(p_passkey uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.webauthn_credentials c
  where c.id = p_passkey and c.user_id = private.current_app_user_id()
$$;

-- Sign in with Apple and the email codes go to, once each, however many logins the account has.
create or replace function private.my_logins()
returns table (provider text, email text)
language sql
stable
security definer
set search_path = ''
as $$
  with caller as materialized (select private.current_app_user_id() as me),
  logins as (
    select l.auth_user_id as id from public.user_auth_links l join caller on l.user_id = caller.me
    union select u.auth_user_id from public.users u join caller on u.id = caller.me where u.auth_user_id is not null
  )
  select distinct i.provider, lower(nullif(a.email, ''))
  from logins
  join auth.identities i on i.user_id = logins.id
  join auth.users a on a.id = logins.id
  where i.provider in ('apple', 'email')
  order by 1, 2
$$;

create function public.my_passkeys()
  returns table (id uuid, credential_id text, aaguid uuid, created_at timestamptz, last_used_at timestamptz, is_synced boolean)
  language sql stable set search_path = '' as $$ select * from private.my_passkeys() $$;
create function public.remove_passkey(p_passkey uuid) returns void
  language sql set search_path = '' as $$ select private.remove_passkey(p_passkey) $$;
create function public.my_logins() returns table (provider text, email text)
  language sql stable set search_path = '' as $$ select * from private.my_logins() $$;

do $$
declare
  signature text;
begin
  foreach signature in array array['my_passkeys()', 'remove_passkey(uuid)', 'my_logins()'] loop
    execute format('revoke all on function private.%s, public.%s from public, anon, authenticated', signature, signature);
    execute format('grant execute on function private.%s, public.%s to authenticated', signature, signature);
  end loop;
end $$;
