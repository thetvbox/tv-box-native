-- How far new sign-ins get: an account, a first show, and a return a day later. Counts only, never names; change the two dates.
with span as (
  select timestamptz '2026-12-21 05:00+00' as opens, timestamptz '2026-12-27 01:50+00' as closes
), logins as (
  select a.id, a.created_at, coalesce(k.user_id, u.id) as member
  from auth.users a
  cross join span
  left join public.user_auth_links k on k.auth_user_id = a.id
  left join public.users u on u.auth_user_id = a.id
  where a.created_at >= span.opens and a.created_at < span.closes
), steps as (
  select l.*,
    exists (select 1 from public.show_started s where s.user_id = l.member)
      or exists (select 1 from public.episode_watched w where w.user_id = l.member)
      or exists (select 1 from public.watchlist w where w.user_id = l.member)
      or exists (select 1 from public.show_ratings r where r.user_id = l.member) as has_show,
    exists (
      select 1 from auth.sessions s where s.user_id = l.id and s.refreshed_at at time zone 'utc' > l.created_at + interval '1 day'
    ) as came_back
  from logins l
)
select
  count(*) as signed_in,
  count(member) as made_an_account,
  count(*) filter (where has_show) as added_a_show,
  count(*) filter (where member is not null and created_at < (select closes from span) - interval '1 day') as members_a_day_old,
  count(*) filter (where came_back and member is not null) as came_back
from steps;
