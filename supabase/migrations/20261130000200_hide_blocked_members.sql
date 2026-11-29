-- Once either member blocks the other, neither sees the other's activity, ratings, lists, or follows, in the app or on the website.

create function private.hidden_by_block(member_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.blocked_between(private.current_app_user_id(), member_id)
$$;
revoke all on function private.hidden_by_block(uuid) from public, anon;
grant execute on function private.hidden_by_block(uuid) to authenticated, service_role;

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
      'using ((select private.current_app_user_id()) is not null and not private.hidden_by_block(user_id))', t);
  end loop;
end $$;

drop policy "Members read follows" on public.follows;
create policy "Members read follows" on public.follows for select to authenticated
  using (
    (select private.current_app_user_id()) is not null
    and not private.hidden_by_block(follower_id) and not private.hidden_by_block(followed_id)
  );
