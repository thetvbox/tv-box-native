-- Additive only: the web and RN apps keep working against these changes.

-- 1. users: native profile columns + case-insensitive username uniqueness
alter table public.users
  add column if not exists first_name text,
  add column if not exists last_name text,
  add column if not exists avatar_path text,
  add column if not exists profile_completed_at timestamptz;

create unique index if not exists users_username_lower_idx
  on public.users (lower(username));

-- Best-effort split of the legacy full_name; users confirm it during onboarding.
update public.users
set first_name = split_part(btrim(full_name), ' ', 1),
    last_name = nullif(btrim(substr(btrim(full_name), length(split_part(btrim(full_name), ' ', 1)) + 1)), '')
where first_name is null
  and last_name is null
  and nullif(btrim(coalesce(full_name, '')), '') is not null;

-- 2. user_auth_links: many auth identities (Apple relay, email, passkey session) -> one public.users row
create table if not exists public.user_auth_links (
  auth_user_id uuid primary key references auth.users (id) on delete cascade,
  user_id uuid not null references public.users (id) on delete cascade,
  provider text not null default 'unknown',
  created_at timestamptz not null default now()
);

create index if not exists user_auth_links_user_id_idx on public.user_auth_links (user_id);

alter table public.user_auth_links enable row level security;
revoke all on public.user_auth_links from anon;

drop policy if exists "Users can read their own auth links" on public.user_auth_links;
create policy "Users can read their own auth links"
  on public.user_auth_links for select to authenticated
  using (auth_user_id = auth.uid());

insert into public.user_auth_links (auth_user_id, user_id, provider)
select auth_user_id, id, 'legacy'
from public.users
where auth_user_id is not null
on conflict (auth_user_id) do nothing;

-- Keeps RN-created accounts linked; never re-points an existing link.
create or replace function public.sync_user_auth_link()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.auth_user_id is not null and new.auth_user_id = auth.uid() then
    insert into public.user_auth_links (auth_user_id, user_id, provider)
    values (new.auth_user_id, new.id, 'legacy')
    on conflict (auth_user_id) do nothing;
  end if;
  return new;
end;
$$;

revoke all on function public.sync_user_auth_link() from public, anon, authenticated;

drop trigger if exists trg_sync_user_auth_link on public.users;
create trigger trg_sync_user_auth_link
  after insert or update of auth_user_id on public.users
  for each row execute function public.sync_user_auth_link();

-- 3. current_app_user_id(): auth.uid() -> public.users.id
create or replace function public.current_app_user_id()
returns uuid
language sql
stable
security definer
set search_path = public
as $$
  select user_id from public.user_auth_links where auth_user_id = auth.uid() limit 1
$$;

revoke all on function public.current_app_user_id() from public, anon;
grant execute on function public.current_app_user_id() to authenticated;

-- Linked identities (e.g. Apple relay) are not users.auth_user_id, so the existing update policy misses them.
drop policy if exists "Linked users can update their own row" on public.users;
create policy "Linked users can update their own row"
  on public.users for update to authenticated
  using (id = public.current_app_user_id())
  with check (id = public.current_app_user_id());

-- 4. user_private_profile: DOB is never stored on the publicly readable users table
create table if not exists public.user_private_profile (
  user_id uuid primary key references public.users (id) on delete cascade,
  date_of_birth date not null check (date_of_birth between date '1900-01-01' and current_date),
  updated_at timestamptz not null default now()
);

alter table public.user_private_profile enable row level security;
revoke all on public.user_private_profile from anon;

drop policy if exists "Owner manages private profile" on public.user_private_profile;
create policy "Owner manages private profile"
  on public.user_private_profile for all to authenticated
  using (user_id = public.current_app_user_id())
  with check (user_id = public.current_app_user_id());

-- 5. user_preferences
create table if not exists public.user_preferences (
  user_id uuid primary key references public.users (id) on delete cascade,
  streaming_provider_ids integer[] not null default '{}',
  genre_ids integer[] not null default '{}',
  updated_at timestamptz not null default now()
);

alter table public.user_preferences enable row level security;
revoke all on public.user_preferences from anon;

drop policy if exists "Owner manages preferences" on public.user_preferences;
create policy "Owner manages preferences"
  on public.user_preferences for all to authenticated
  using (user_id = public.current_app_user_id())
  with check (user_id = public.current_app_user_id());

-- 6. passkey_login_challenges: usernameless login; webauthn_challenges.user_id is NOT NULL so it can't be reused
create table if not exists public.passkey_login_challenges (
  id uuid primary key default gen_random_uuid(),
  challenge text not null,
  expires_at timestamptz not null,
  created_at timestamptz not null default now()
);

alter table public.passkey_login_challenges enable row level security;
revoke all on public.passkey_login_challenges from anon, authenticated;

-- 7. username_available(): case-insensitive, validates the allowed pattern
create or replace function public.username_available(candidate text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select candidate ~ '^[a-zA-Z0-9_]{3,20}$'
    and not exists (select 1 from public.users where lower(username) = lower(candidate))
$$;

revoke all on function public.username_available(text) from public;
grant execute on function public.username_available(text) to anon, authenticated;

-- 8. avatars bucket: public read, each user writes only under <users.id>/
insert into storage.buckets (id, name, public)
values ('avatars', 'avatars', true)
on conflict (id) do nothing;

drop policy if exists "Avatars are publicly readable" on storage.objects;
create policy "Avatars are publicly readable"
  on storage.objects for select
  using (bucket_id = 'avatars');

drop policy if exists "Users upload their own avatar" on storage.objects;
create policy "Users upload their own avatar"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = public.current_app_user_id()::text);

drop policy if exists "Users update their own avatar" on storage.objects;
create policy "Users update their own avatar"
  on storage.objects for update to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = public.current_app_user_id()::text)
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = public.current_app_user_id()::text);

drop policy if exists "Users delete their own avatar" on storage.objects;
create policy "Users delete their own avatar"
  on storage.objects for delete to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = public.current_app_user_id()::text);
