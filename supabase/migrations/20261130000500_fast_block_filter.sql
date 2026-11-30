-- Hides blocked members with one lookup per query rather than one per row: checking every row made the group's reads take
-- seconds (counting 10,000 watched episodes took 6.6 s), slowing every page in the app and on the website.

-- Everyone the signed-in member has blocked or been blocked by.
create function private.blocked_member_ids()
returns uuid[]
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(array_agg(case when b.blocker_id = caller.me then b.blocked_id else b.blocker_id end), '{}'::uuid[])
  from (select private.current_app_user_id() as me) caller
  join public.blocks b on caller.me in (b.blocker_id, b.blocked_id)
$$;
revoke all on function private.blocked_member_ids() from public, anon;
grant execute on function private.blocked_member_ids() to authenticated, service_role;

-- Wrapped in a select, so Postgres works the list out once for the whole query.
do $$
declare
  t text;
begin
  foreach t in array array[
    'episode_ratings', 'episode_watched', 'season_ratings', 'show_dropped', 'show_lists', 'show_ratings',
    'show_rewatches', 'show_started', 'show_watching_dismissed', 'watchlist'
  ] loop
    execute format('drop policy "Members read %1$s" on public.%1$I', t);
    execute format(
      'create policy "Members read %1$s" on public.%1$I for select to authenticated '
      'using ((select private.current_app_user_id()) is not null '
      'and not (user_id = any ((select private.blocked_member_ids())::uuid[])))', t);
  end loop;
end $$;

drop policy "Members read follows" on public.follows;
create policy "Members read follows" on public.follows for select to authenticated
  using (
    (select private.current_app_user_id()) is not null
    and not (follower_id = any ((select private.blocked_member_ids())::uuid[]))
    and not (followed_id = any ((select private.blocked_member_ids())::uuid[]))
  );

drop function private.hidden_by_block(uuid);
