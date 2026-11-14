-- Run: psql "postgresql://postgres:postgres@127.0.0.1:54322/postgres" -v ON_ERROR_STOP=1 -f supabase/tests/realtime_group_activity.sql
-- Everything runs in one transaction that is rolled back.
begin;

do $$
declare
  activity_table text;
begin
  foreach activity_table in array array[
    'show_ratings', 'episode_watched', 'season_ratings', 'show_started', 'show_watching_dismissed', 'show_dropped', 'follows'
  ] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = activity_table
    ) then
      raise exception 'FAIL % is not published to Realtime', activity_table;
    end if;
    if not (select relrowsecurity from pg_class where oid = format('public.%I', activity_table)::regclass) then
      raise exception 'FAIL % is published without row level security', activity_table;
    end if;
  end loop;
  if exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and tablename in ('users', 'apns_devices', 'notifications', 'personal_access_tokens')
  ) then
    raise exception 'FAIL a private table is published to Realtime';
  end if;
  raise notice 'PASS Realtime publishes the group activity tables, each behind row level security';
end $$;

rollback;
