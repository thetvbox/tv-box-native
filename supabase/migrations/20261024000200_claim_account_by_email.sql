-- Links the caller's verified-email identity to the existing public.users row with that email, server-side.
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
