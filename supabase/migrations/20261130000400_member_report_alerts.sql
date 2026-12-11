-- Pushes each new member report to the moderators' iPhones through alert-member-report, so it's reviewed within the 24 hours
-- the Terms of Use promise. Only the function reads the moderators, with the service role.

create table public.moderators (
  user_id uuid primary key references public.users (id) on delete cascade
);
alter table public.moderators enable row level security;
revoke all on public.moderators from anon, authenticated;

alter table public.member_reports add column alerted_at timestamptz;

create function private.alert_moderators_on_report()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  alert_url text;
begin
  select decrypted_secret into alert_url from vault.decrypted_secrets where name = 'member_report_alert_url';
  if alert_url is not null then
    perform net.http_post(
      url := alert_url,
      headers := jsonb_build_object('Content-Type', 'application/json'),
      body := jsonb_build_object('id', new.id)
    );
  end if;
  return new;
end
$$;
revoke all on function private.alert_moderators_on_report() from public, anon, authenticated;
create trigger alert_moderators_on_report after insert on public.member_reports
  for each row execute function private.alert_moderators_on_report();
