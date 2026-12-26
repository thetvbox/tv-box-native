-- Once the functions and the website read emails from private.member_emails, public.users shows a stand-in to everyone.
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
    new.email := new.id || '@hidden.invalid';
  end if;
  return new;
end;
$$;

update public.users u
set email = u.id || '@hidden.invalid'
from private.member_emails e
where e.user_id = u.id and u.email not like '%.invalid';
