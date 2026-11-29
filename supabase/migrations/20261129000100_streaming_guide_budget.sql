-- Keeps the Streaming Availability API inside its free monthly quota however many members use the app: every call the
-- streaming-guide function makes is first counted against a monthly allowance per kind (charts, watch links), and a region's
-- charts are refreshed by one request at a time, so a crowd opening Search together still costs a single refresh.

create table if not exists public.streaming_api_usage (
  month date not null,
  kind text not null check (kind in ('charts', 'links')),
  calls integer not null default 0 check (calls >= 0),
  primary key (month, kind)
);

alter table public.streaming_api_usage enable row level security;
revoke all on table public.streaming_api_usage from anon, authenticated;

alter table public.streaming_charts add column if not exists claimed_until timestamptz;

-- Counts calls against this month's allowance for a kind, all or nothing; false once they would go over it.
create or replace function public.spend_streaming_calls(p_kind text, p_calls integer, p_limit integer)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  this_month date := date_trunc('month', now())::date;
begin
  insert into public.streaming_api_usage (month, kind) values (this_month, p_kind) on conflict do nothing;
  update public.streaming_api_usage
     set calls = calls + p_calls
   where month = this_month and kind = p_kind and calls + p_calls <= p_limit;
  return found;
end;
$$;

-- Lets one request refresh a region's charts once they're older than p_stale_before; any other request meanwhile gets false
-- and serves the cache. The claim lapses after p_hold in case the refresh never finishes.
create or replace function public.claim_streaming_charts(p_region text, p_stale_before timestamptz, p_hold interval)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.streaming_charts (region, charts, fetched_at) values (p_region, '[]'::jsonb, 'epoch') on conflict do nothing;
  update public.streaming_charts
     set claimed_until = now() + p_hold
   where region = p_region
     and fetched_at < p_stale_before
     and (claimed_until is null or claimed_until < now());
  return found;
end;
$$;

revoke all on function public.spend_streaming_calls(text, integer, integer) from public, anon, authenticated;
revoke all on function public.claim_streaming_charts(text, timestamptz, interval) from public, anon, authenticated;
grant execute on function public.spend_streaming_calls(text, integer, integer) to service_role;
grant execute on function public.claim_streaming_charts(text, timestamptz, interval) to service_role;
