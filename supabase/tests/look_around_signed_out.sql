begin;
\ir support/helpers.sql

-- Signed out, season numbers are the one thing to read, and there's nothing to write or call.
insert into public.season_splits (show_id, tmdb_season, part_sizes) values (999999921, 1, '{5,5}');
select pg_temp.expect('signed out, a split show keeps its numbering',
  pg_temp.count_as(null, 'select count(*) from public.season_splits where show_id = 999999921'), 1);
select pg_temp.expect('but can''t be renumbered',
  pg_temp.rows_as(null, $q$insert into public.season_splits (show_id, tmdb_season, part_sizes) values (999999922, 1, '{5,5}')$q$), -1);
select pg_temp.expect('no other table or view can be read', (
  select coalesce(string_agg(relname, ', ' order by relname), 'none') from pg_class
  where relnamespace = 'public'::regnamespace and relkind in ('r', 'v', 'm', 'p', 'f') and relname <> 'season_splits'
    and (has_table_privilege('anon', oid, 'select') or has_any_column_privilege('anon', oid, 'select'))), 'none');
select pg_temp.expect('nothing can be written', (
  select coalesce(string_agg(relname, ', ' order by relname), 'none') from pg_class
  where relnamespace = 'public'::regnamespace and relkind in ('r', 'v', 'm', 'p', 'f')
    and (has_table_privilege('anon', oid, 'insert, update, delete, truncate') or has_any_column_privilege('anon', oid, 'insert, update'))), 'none');
select pg_temp.expect('nothing can be called', (
  select coalesce(string_agg(proname, ', ' order by proname), 'none') from pg_proc
  where pronamespace = 'public'::regnamespace and has_function_privilege('anon', oid, 'execute')), 'none');

rollback;
