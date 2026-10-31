-- Pushes carry only the notification id, go to the URL in the Vault (send_push_url), and are sent at most once.

create extension if not exists pg_net with schema extensions;

-- Sends the new notification's id to send-push, which loads and claims the row itself.
create or replace function public.send_push_on_notification()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  push_url text;
begin
  select decrypted_secret into push_url from vault.decrypted_secrets where name = 'send_push_url';
  if push_url is null or new.pushed_at is not null then
    return new;
  end if;
  perform net.http_post(
    url := push_url,
    headers := jsonb_build_object('Content-Type', 'application/json'),
    body := jsonb_build_object('id', new.id)
  );
  return new;
end;
$$;
