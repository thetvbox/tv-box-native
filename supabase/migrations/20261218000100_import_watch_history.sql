-- Imports a member's watch history from another tracker in one call: episodes already logged keep their own dates, and
-- finishing a show through an import tells no followers, since a backfill isn't news. The website's season renumbering stays quiet too.
create or replace function public.notify_on_show_finished()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  watched_count integer;
  already_notified boolean;
begin
  -- The website renumbers seasons with this set, and that moves episodes rather than finishing shows.
  if current_setting('app.renumbering_seasons', true) = 'on' then
    return new;
  end if;
  if coalesce(current_setting('tvbox.importing', true), '') = 'on' then
    return new;
  end if;

  if new.show_total_episodes is null or new.show_total_episodes <= 0 then
    return new;
  end if;

  select count(*) into watched_count
  from public.episode_watched
  where user_id = new.user_id and show_id = new.show_id;

  if watched_count < new.show_total_episodes then
    return new;
  end if;

  select exists(
    select 1 from public.notifications
    where actor_id = new.user_id and show_id = new.show_id and type = 'show_finished'
  ) into already_notified;

  if already_notified then
    return new;
  end if;

  insert into public.notifications (user_id, actor_id, actor_username, type, show_id, show_name, show_poster_path, episode_count)
  select f.follower_id, new.user_id, u.username, 'show_finished', new.show_id, new.show_name, new.show_poster_path, new.show_total_episodes
  from public.follows f
  join public.users u on u.id = new.user_id
  where f.followed_id = new.user_id
    and f.follower_id <> new.user_id;

  return new;
end;
$$;

revoke all on function public.notify_on_show_finished() from public, anon, authenticated;

-- Runs as the caller, so the table's own policies decide whose rows may be written; returns how many episodes were new.
create or replace function public.import_watched_episodes(p_rows jsonb)
returns integer
language plpgsql
security invoker
set search_path = ''
as $$
declare
  added integer;
begin
  perform set_config('tvbox.importing', 'on', true);
  insert into public.episode_watched (
    user_id, show_id, show_name, show_poster_path, show_total_episodes, season_number, episode_number, episode_name,
    watched_at, watched_at_unknown, runtime_minutes
  )
  select r.user_id, r.show_id, r.show_name, r.show_poster_path, r.show_total_episodes, r.season_number, r.episode_number,
    r.episode_name, coalesce(r.watched_at, now()), coalesce(r.watched_at_unknown, false), r.runtime_minutes
  from jsonb_to_recordset(p_rows) as r(
    user_id uuid, show_id integer, show_name text, show_poster_path text, show_total_episodes integer, season_number integer,
    episode_number integer, episode_name text, watched_at timestamptz, watched_at_unknown boolean, runtime_minutes integer
  )
  on conflict (user_id, show_id, season_number, episode_number) do nothing;
  get diagnostics added = row_count;
  perform set_config('tvbox.importing', 'off', true);
  return added;
end;
$$;

revoke all on function public.import_watched_episodes(jsonb) from public, anon;
grant execute on function public.import_watched_episodes(jsonb) to authenticated;
