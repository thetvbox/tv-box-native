-- A Sunday push about what the people a member follows watched that week, sent by the weekly-digest function, with an opt-out.

-- Members who turned the weekly digest off in Settings.
create table if not exists public.weekly_digest_opt_outs (
  user_id uuid primary key references public.users(id) on delete cascade,
  created_at timestamptz not null default now()
);
alter table public.weekly_digest_opt_outs enable row level security;
revoke all on public.weekly_digest_opt_outs from anon;
grant select, insert, delete on public.weekly_digest_opt_outs to authenticated;
create policy "Members read their digest choice" on public.weekly_digest_opt_outs for select to authenticated
  using (user_id = (select private.current_app_user_id()));
create policy "Members turn their digest off" on public.weekly_digest_opt_outs for insert to authenticated
  with check (user_id = (select private.current_app_user_id()));
create policy "Members turn their digest back on" on public.weekly_digest_opt_outs for delete to authenticated
  using (user_id = (select private.current_app_user_id()));

-- Which week each member was sent, so a retried run never sends twice; only the function reads it.
create table if not exists public.weekly_digests (
  user_id uuid not null references public.users(id) on delete cascade,
  week_start date not null,
  sent_at timestamptz not null default now(),
  primary key (user_id, week_start)
);
alter table public.weekly_digests enable row level security;
revoke all on public.weekly_digests from anon, authenticated;
comment on table public.weekly_digests is 'Server-only: written by the weekly-digest function with the service role.';

-- For each member with an iPhone and the digest on, each person they follow who watched since then: episodes and their main show.
create or replace function private.weekly_digest_entries(p_since timestamptz)
returns table (recipient_id uuid, friend_username text, episodes integer, top_show text)
language sql
stable
security definer
set search_path = ''
as $$
  with shows as (
    select w.user_id, w.show_name, count(*)::integer as episodes
    from public.episode_watched w
    where w.watched_at >= p_since and not w.watched_at_unknown
    group by w.user_id, w.show_name
  ), friends as (
    select user_id, sum(episodes)::integer as episodes,
      (array_agg(show_name order by episodes desc, show_name))[1] as top_show
    from shows
    group by user_id
  )
  select f.follower_id, u.username, friends.episodes, friends.top_show
  from public.follows f
  join friends on friends.user_id = f.followed_id
  join public.users u on u.id = f.followed_id
  where u.username is not null
    and exists (select 1 from public.apns_devices d where d.user_id = f.follower_id)
    and not exists (select 1 from public.weekly_digest_opt_outs o where o.user_id = f.follower_id)
    and not private.blocked_between(f.follower_id, f.followed_id)
  order by f.follower_id, friends.episodes desc, u.username
$$;
revoke all on function private.weekly_digest_entries(timestamptz) from public, anon, authenticated;
grant execute on function private.weekly_digest_entries(timestamptz) to service_role;

create or replace function public.weekly_digest_entries(p_since timestamptz)
returns table (recipient_id uuid, friend_username text, episodes integer, top_show text)
language sql
set search_path = ''
as $$ select * from private.weekly_digest_entries(p_since) $$;
revoke all on function public.weekly_digest_entries(timestamptz) from public, anon, authenticated;
grant execute on function public.weekly_digest_entries(timestamptz) to service_role;

-- Starts the weekly-digest function once its address is in the vault; until then the schedule does nothing.
create or replace function private.request_weekly_digest()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  digest_url text;
begin
  select decrypted_secret into digest_url from vault.decrypted_secrets where name = 'weekly_digest_url';
  if digest_url is not null then
    perform net.http_post(url := digest_url, headers := jsonb_build_object('Content-Type', 'application/json'), body := '{}'::jsonb);
  end if;
end;
$$;
revoke all on function private.request_weekly_digest() from public, anon, authenticated;

-- Sundays at 14:00 UTC, mid-morning across the US.
create extension if not exists pg_cron;
select cron.schedule('weekly-digest', '0 14 * * 0', 'select private.request_weekly_digest()');
