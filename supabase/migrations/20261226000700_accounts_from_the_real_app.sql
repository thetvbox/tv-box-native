-- The sign-ins that Apple's App Attest showed to come from the real TV Box on a real device; only the server reads or writes them.
create table public.app_checks (
  auth_user_id uuid primary key references auth.users (id) on delete cascade,
  key_id text not null unique check (char_length(key_id) <= 100),
  created_at timestamptz not null default now()
);
alter table public.app_checks enable row level security;
revoke all on public.app_checks from public, anon, authenticated;
grant select, insert, delete on public.app_checks to service_role;

create table private.app_check_challenges (
  auth_user_id uuid primary key references auth.users (id) on delete cascade,
  challenge text not null,
  expires_at timestamptz not null default now() + interval '5 minutes'
);
alter table private.app_check_challenges enable row level security;
revoke all on private.app_check_challenges from public, anon, authenticated;

create or replace function public.start_app_check(p_login uuid, p_challenge text)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into private.app_check_challenges (auth_user_id, challenge) values (p_login, p_challenge)
  on conflict (auth_user_id) do update set challenge = excluded.challenge, expires_at = excluded.expires_at
$$;

-- Each challenge is good once, and for a few minutes.
create or replace function public.take_app_check(p_login uuid)
returns text
language sql
security definer
set search_path = ''
as $$
  with taken as (delete from private.app_check_challenges where auth_user_id = p_login returning challenge, expires_at)
  select challenge from taken where expires_at > now()
$$;
revoke all on function public.start_app_check(uuid, text), public.take_app_check(uuid) from public, anon, authenticated;
grant execute on function public.start_app_check(uuid, text), public.take_app_check(uuid) to service_role;

-- Off until most people have the version of the app that can prove itself; turned on with one update.
create table private.switches (
  name text primary key,
  is_on boolean not null
);
alter table private.switches enable row level security;
revoke all on private.switches from public, anon, authenticated;
insert into private.switches (name, is_on) values ('accounts_need_app_check', false);

-- New accounts are made in the app: a web page can't make one, and once the switch is on, nor can anything but the real app.
create or replace function private.require_real_app()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if coalesce(auth.role(), '') not in ('anon', 'authenticated') then
    return new;
  end if;
  if nullif(current_setting('request.headers', true), '')::jsonb ? 'origin' then
    raise exception 'New accounts are made in the TV Box app for iPhone and iPad.' using errcode = '42501', hint = 'app_check';
  end if;
  if (select is_on from private.switches where name = 'accounts_need_app_check')
    and not exists (select 1 from public.app_checks where auth_user_id = auth.uid()) then
    raise exception 'Update TV Box from the App Store, then create your account.' using errcode = '42501', hint = 'app_check';
  end if;
  return new;
end;
$$;
revoke all on function private.require_real_app() from public, anon, authenticated;
create trigger accounts_come_from_the_real_app before insert on public.users
  for each row execute function private.require_real_app();
