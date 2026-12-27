-- Someone looking around before signing in sees a split show's seasons numbered as members do; the table holds nothing about anyone.
grant select on public.season_splits to anon;
drop policy if exists "Anyone signed out reads season splits" on public.season_splits;
create policy "Anyone signed out reads season splits" on public.season_splits for select to anon using (true);
