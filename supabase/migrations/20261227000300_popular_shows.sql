-- What TV Box as a whole is watching: shows and totals, never people. Worked out once a day, so nobody can see one person move a number.

create table public.popular_shows (
  rank integer primary key,
  show_id integer not null unique,
  show_name text not null,
  show_poster_path text,
  members integer not null check (members >= 5)
);
alter table public.popular_shows enable row level security;
revoke all on public.popular_shows from public, anon, authenticated;
grant select on public.popular_shows to authenticated;
create policy "Members read popular shows" on public.popular_shows for select to authenticated
  using ((select private.current_app_user_id()) is not null);

-- The 20 shows most members started or watched in the last week, once five have; accounts made in the last day don't count.
-- The name most of them saved is shown, so one member can't put words of their own on everyone's screen.
create or replace function private.work_out_popular_shows()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.popular_shows where true;
  insert into public.popular_shows (rank, show_id, show_name, show_poster_path, members)
  select row_number() over (order by counted.members desc, counted.latest desc, counted.show_id), counted.show_id,
    counted.show_name, counted.show_poster_path, counted.members
  from (
    select seen.show_id, count(distinct seen.user_id)::integer as members, max(seen.at) as latest,
      mode() within group (order by seen.show_name) as show_name,
      mode() within group (order by seen.show_poster_path) as show_poster_path
    from (
      select s.user_id, s.show_id, s.show_name, s.show_poster_path, s.started_at as at
      from public.show_started s where s.started_at between now() - interval '7 days' and now()
      union all
      select w.user_id, w.show_id, w.show_name, w.show_poster_path, w.watched_at
      from public.episode_watched w where w.watched_at between now() - interval '7 days' and now() and not w.watched_at_unknown
    ) seen
    join public.users u on u.id = seen.user_id and u.created_at < now() - interval '1 day'
    group by seen.show_id
    having count(distinct seen.user_id) >= 5
  ) counted
  order by counted.members desc, counted.latest desc, counted.show_id
  limit 20;
end;
$$;
revoke all on function private.work_out_popular_shows() from public, anon, authenticated;
select cron.schedule('popular-shows', '10 9 * * *', 'select private.work_out_popular_shows()');
