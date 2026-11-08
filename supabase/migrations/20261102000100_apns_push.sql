-- iPhone pushes: APNs device tokens, a once-only claim for the APNs send, and a trigger that hands each new notification to send-apns.

create table if not exists public.apns_devices (
  token text primary key check (token ~ '^[0-9a-f]{64,}$'),
  user_id uuid not null references public.users(id) on delete cascade,
  environment text not null check (environment in ('sandbox', 'production')),
  updated_at timestamptz not null default now()
);
create index if not exists apns_devices_user_id_idx on public.apns_devices (user_id);

alter table public.apns_devices enable row level security;
revoke all on public.apns_devices from anon;

drop policy if exists "Owners read their APNs devices" on public.apns_devices;
drop policy if exists "Owners remove their APNs devices" on public.apns_devices;
create policy "Owners read their APNs devices" on public.apns_devices for select to authenticated
  using (user_id = (select private.current_app_user_id()));
create policy "Owners remove their APNs devices" on public.apns_devices for delete to authenticated
  using (user_id = (select private.current_app_user_id()));

-- Saves an iPhone's APNs token for the signed-in member, taking it over from whoever had that phone before.
create or replace function private.register_apns_device(p_token text, p_environment text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.current_app_user_id();
begin
  if me is null then
    raise exception 'Sign in to turn on notifications.' using errcode = '42501';
  end if;
  insert into public.apns_devices (token, user_id, environment)
  values (lower(p_token), me, p_environment)
  on conflict (token) do update set user_id = excluded.user_id, environment = excluded.environment, updated_at = now();
end;
$$;
revoke all on function private.register_apns_device(text, text) from public, anon;
grant execute on function private.register_apns_device(text, text) to authenticated, service_role;

create or replace function public.register_apns_device(p_token text, p_environment text)
returns void
language sql
set search_path = ''
as $$ select private.register_apns_device(p_token, p_environment) $$;
revoke all on function public.register_apns_device(text, text) from public, anon;
grant execute on function public.register_apns_device(text, text) to authenticated, service_role;

alter table public.notifications add column if not exists apns_pushed_at timestamptz;

-- Sends the new notification's id to send-apns when the recipient has an iPhone registered.
create or replace function public.send_apns_on_notification()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  apns_url text;
begin
  select decrypted_secret into apns_url from vault.decrypted_secrets where name = 'send_apns_url';
  if apns_url is null or new.apns_pushed_at is not null then
    return new;
  end if;
  if not exists (select 1 from public.apns_devices where user_id = new.user_id) then
    return new;
  end if;
  perform net.http_post(
    url := apns_url,
    headers := jsonb_build_object('Content-Type', 'application/json'),
    body := jsonb_build_object('id', new.id)
  );
  return new;
end;
$$;
revoke all on function public.send_apns_on_notification() from public, anon, authenticated;

drop trigger if exists trg_send_apns_on_notification on public.notifications;
create trigger trg_send_apns_on_notification
  after insert on public.notifications
  for each row execute function public.send_apns_on_notification();
