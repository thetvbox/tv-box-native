-- Caches the streaming-guide Edge Function keeps of the Streaming Availability API: each region's charts (every service's
-- official top shows, what just arrived, and what is leaving), refreshed once a day, and the links that open a show in its
-- streaming app, refreshed once a week. Only the function reads and writes them, with the service role, so the API's key and
-- quota stay on the server and the app makes one quick call.

create table if not exists public.streaming_charts (
  region text primary key check (region ~ '^[a-z]{2}$'),
  charts jsonb not null default '[]'::jsonb,
  fetched_at timestamptz not null default now()
);

create table if not exists public.show_watch_links (
  region text not null check (region ~ '^[a-z]{2}$'),
  show_id integer not null,
  links jsonb not null default '[]'::jsonb,
  fetched_at timestamptz not null default now(),
  primary key (region, show_id)
);

alter table public.streaming_charts enable row level security;
alter table public.show_watch_links enable row level security;

revoke all on table public.streaming_charts from anon, authenticated;
revoke all on table public.show_watch_links from anon, authenticated;
