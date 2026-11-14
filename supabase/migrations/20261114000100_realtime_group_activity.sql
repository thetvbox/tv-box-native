-- Lets members' apps hear the moment anyone in the group rates, watches, starts, sets aside, drops, or follows, so Activity updates live.
-- Realtime applies each table's row-level security to every listener, so nobody hears a change they couldn't already read.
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
      execute format('alter publication supabase_realtime add table public.%I', activity_table);
    end if;
  end loop;
end $$;
