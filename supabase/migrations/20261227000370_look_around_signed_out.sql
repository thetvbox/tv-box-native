-- Someone looking around before signing in sees a split show's seasons numbered as members do; the table holds nothing about anyone.
grant select on public.season_splits to anon;
drop policy if exists "Anyone signed out reads season splits" on public.season_splits;
create policy "Anyone signed out reads season splits" on public.season_splits for select to anon using (true);

-- These two only ever showed signed-out visitors nothing, so they needn't be offered to them.
revoke all on public.episode_watched_show_summary, public.episode_watched_undated_summary from anon;
