-- Apple leaves the email out of some sign-ins, so their accounts get one that can never be written to instead of being refused.
create or replace function public.guard_user_identity_columns()
returns trigger
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_login_email text;
begin
  if coalesce(auth.role(), '') not in ('anon', 'authenticated') then
    return new;
  end if;

  if tg_op = 'INSERT' then
    if new.auth_user_id is not null and new.auth_user_id is distinct from auth.uid() then
      raise exception 'auth_user_id must be your own login' using errcode = '42501';
    end if;
    select lower(nullif(email, '')) into v_login_email from auth.users where id = auth.uid();
    if not found then
      raise exception 'sign in again' using errcode = '42501';
    end if;
    if v_login_email is null then
      new.email := auth.uid() || '@no-email.invalid';
    elsif lower(new.email) is distinct from v_login_email then
      raise exception 'email must be your own login''s email' using errcode = '42501';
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

revoke all on function public.guard_user_identity_columns() from public, anon, authenticated;
