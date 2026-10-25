-- API clients can no longer rewrite the columns that bind a users row to a login.
create or replace function public.guard_user_identity_columns()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if coalesce(auth.role(), '') not in ('anon', 'authenticated') then
    return new;
  end if;

  if tg_op = 'INSERT' then
    if new.auth_user_id is not null and new.auth_user_id is distinct from auth.uid() then
      raise exception 'auth_user_id must be your own login' using errcode = '42501';
    end if;
    return new;
  end if;

  if new.email is distinct from old.email then
    raise exception 'email cannot be changed' using errcode = '42501';
  end if;

  if new.auth_user_id is distinct from old.auth_user_id
     and not (old.auth_user_id is null and new.auth_user_id = auth.uid()) then
    raise exception 'auth_user_id cannot be changed' using errcode = '42501';
  end if;

  return new;
end;
$$;

drop trigger if exists trg_guard_user_identity_columns on public.users;
create trigger trg_guard_user_identity_columns
  before insert or update on public.users
  for each row execute function public.guard_user_identity_columns();

-- Emails differing only by case must not coexist, or one login could match two accounts.
do $$
begin
  if exists (select 1 from public.users group by lower(email) having count(*) > 1) then
    raise exception 'users.email has case-insensitive duplicates; resolve them before applying this migration';
  end if;
end $$;

create unique index if not exists users_email_lower_idx on public.users (lower(email));

-- Claims only an account whose existing logins all share the caller's verified email.
create or replace function public.claim_account_by_email()
returns uuid
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_auth_id uuid := auth.uid();
  v_email text;
  v_user_id uuid;
begin
  if v_auth_id is null then
    return null;
  end if;

  select user_id into v_user_id from public.user_auth_links where auth_user_id = v_auth_id;
  if v_user_id is not null then
    return v_user_id;
  end if;

  select lower(email) into v_email from auth.users where id = v_auth_id and email_confirmed_at is not null;
  if v_email is null then
    return null;
  end if;

  select id into v_user_id from public.users where lower(email) = v_email;
  if v_user_id is null then
    return null;
  end if;

  if exists (
    select 1
    from public.user_auth_links l
    join auth.users a on a.id = l.auth_user_id
    where l.user_id = v_user_id
      and lower(coalesce(a.email, '')) <> v_email
  ) then
    return null;
  end if;

  insert into public.user_auth_links (auth_user_id, user_id, provider)
  select id, v_user_id, coalesce(raw_app_meta_data ->> 'provider', 'email')
  from auth.users
  where id = v_auth_id
  on conflict (auth_user_id) do nothing;

  update public.users set auth_user_id = v_auth_id where id = v_user_id and auth_user_id is null;

  return v_user_id;
end;
$$;

revoke all on function public.claim_account_by_email() from public, anon;
grant execute on function public.claim_account_by_email() to authenticated;
