-- A blocked member's list items are hidden along with their lists, and nobody can move a reaction onto someone who blocked them.
drop policy "Members read list items" on public.show_list_items;
create policy "Members read list items" on public.show_list_items for select to authenticated
  using (list_id in (select id from public.show_lists));

drop policy "Members change their reactions" on public.activity_reactions;
create policy "Members change their reactions" on public.activity_reactions for update to authenticated
  using (user_id = (select private.current_app_user_id()))
  with check (
    user_id = (select private.current_app_user_id())
    and not (event_user_id = any ((select private.blocked_member_ids())::uuid[]))
  );

-- An episode's page asks for everyone who watched one episode, which no index started with.
create index if not exists episode_watched_episode_idx on public.episode_watched (show_id, season_number, episode_number);

-- Each of these repeats the start of a longer index the table already has.
drop index if exists
  public.episode_watched_user_id_idx, public.episode_watched_user_show_idx,
  public.episode_ratings_user_id_idx, public.episode_ratings_user_show_idx,
  public.season_ratings_user_id_idx, public.season_ratings_user_show_idx,
  public.show_ratings_user_id_idx, public.show_started_user_id_idx, public.show_dropped_user_id_idx,
  public.show_watching_dismissed_user_id_idx, public.watchlist_user_id_idx, public.show_rewatches_user_id_idx,
  public.follows_follower_id_idx, public.show_list_items_list_id_idx, public.activity_reactions_event_idx;
