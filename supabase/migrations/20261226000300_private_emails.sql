-- Every member could read every other member's email from public.users. Emails move to a table only the server reads.
create table private.member_emails (
  user_id uuid primary key references public.users (id) on delete cascade deferrable initially deferred,
  email text not null constraint member_emails_email_key unique
);
alter table private.member_emails enable row level security;
revoke all on private.member_emails from public, anon, authenticated;

insert into private.member_emails (user_id, email)
select id, lower(email) from public.users where email not like '%.invalid';

-- Keeps the real email out of members' reach as an account is made or its email changes; hiding it in public.users comes next.
create or replace function private.keep_member_email()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.email not like '%.invalid' then
    insert into private.member_emails (user_id, email) values (new.id, lower(new.email))
    on conflict (user_id) do update set email = excluded.email;
  end if;
  return new;
end;
$$;
revoke all on function private.keep_member_email() from public, anon, authenticated;

-- Named to run after the rule that checks the email is the login's own.
create trigger zz_keep_member_email before insert or update of email on public.users
  for each row execute function private.keep_member_email();

-- The account an email belongs to, and an account's email, for the server's own functions.
create or replace function public.account_for_email(p_email text)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select user_id from private.member_emails where email = lower(trim(p_email))
$$;
create or replace function public.email_for_account(p_user_id uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select email from private.member_emails where user_id = p_user_id
$$;
revoke all on function public.account_for_email(text), public.email_for_account(uuid) from public, anon, authenticated;
grant execute on function public.account_for_email(text), public.email_for_account(uuid) to service_role;

-- Finding an older web account by its login's verified email now reads the private table.
create or replace function private.current_app_user_id()
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select user_id from public.user_auth_links where auth_user_id = auth.uid() limit 1),
    (select id from public.users where auth_user_id = auth.uid() limit 1),
    (
      select u.id
      from auth.users a
      join private.member_emails e on e.email = lower(a.email)
      join public.users u on u.id = e.user_id
      where a.id = auth.uid()
        and a.email_confirmed_at is not null
        and u.auth_user_id is null
        and not exists (select 1 from public.user_auth_links l where l.user_id = u.id)
      limit 1
    )
  )
$$;

create or replace function private.claim_account_by_email()
returns uuid
language plpgsql
security definer
set search_path = ''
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

  select user_id into v_user_id from private.member_emails where email = v_email;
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
