-- Counts what a member, or an address, has done in a day, so nothing automated can flood the database or other members' phones.
create table private.attempts (
  kind text not null,
  key text not null,
  day date not null default (now() at time zone 'utc')::date,
  count integer not null,
  primary key (kind, key, day)
);
alter table private.attempts enable row level security;
revoke all on private.attempts from public, anon, authenticated;

create or replace function private.spend_attempts(p_kind text, p_key text, p_amount integer, p_limit integer)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  spent integer;
begin
  insert into private.attempts as a (kind, key, count) values (p_kind, p_key, p_amount)
  on conflict (kind, key, day) do update set count = a.count + excluded.count
  returning a.count into spent;
  return spent <= p_limit;
end;
$$;
revoke all on function private.spend_attempts(text, text, integer, integer) from public, anon, authenticated;

-- For the server's own functions, which count callers the database can't see.
create or replace function public.spend_attempt(p_kind text, p_key text, p_limit integer)
returns boolean
language sql
security definer
set search_path = ''
as $$
  select private.spend_attempts(p_kind, p_key, 1, p_limit)
$$;
revoke all on function public.spend_attempt(text, text, integer) from public, anon, authenticated;
grant execute on function public.spend_attempt(text, text, integer) to service_role;

select cron.schedule('forget-old-attempts', '20 5 * * *',
  $$delete from private.attempts where day < (now() at time zone 'utc')::date - 2$$);

-- One count per statement, however many rows it adds, so a long import stays fast.
create or replace function private.limit_member_writes()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.current_app_user_id();
  added integer;
begin
  -- Rows other triggers write, such as a notice to each follower, aren't the member's own doing.
  if me is null or pg_trigger_depth() > 1 then
    return null;
  end if;
  select count(*) into added from changed;
  if added > 0 and not private.spend_attempts(tg_table_name || '-' || lower(tg_op), me::text, added, tg_argv[0]::integer) then
    raise exception 'That''s a lot for one day. Try again tomorrow.' using errcode = '53400';
  end if;
  return null;
end;
$$;
revoke all on function private.limit_member_writes() from public, anon, authenticated;

do $$
declare
  rule record;
begin
  for rule in
    select * from (values
      ('episode_watched', 60000), ('show_list_items', 5000), ('show_ratings', 5000), ('season_ratings', 5000),
      ('episode_ratings', 10000), ('watchlist', 5000), ('show_started', 5000), ('show_dropped', 5000),
      ('show_watching_dismissed', 5000), ('show_rewatches', 1000), ('notifications', 2000),
      ('show_lists', 100), ('follows', 200), ('activity_reactions', 500), ('blocks', 500), ('member_reports', 20),
      ('personal_access_tokens', 20), ('push_subscriptions', 50), ('apns_devices', 50), ('show_streaming_overrides', 50)
    ) as limits (table_name, most)
  loop
    execute format(
      'create trigger limit_member_inserts after insert on public.%I referencing new table as changed
         for each statement execute function private.limit_member_writes(%L)', rule.table_name, rule.most);
  end loop;
end $$;

-- Where a show streams is shared by everyone, so changing and clearing it count too.
create trigger limit_member_updates after update on public.show_streaming_overrides
  referencing new table as changed for each statement execute function private.limit_member_writes(50);
create trigger limit_member_deletes after delete on public.show_streaming_overrides
  referencing old table as changed for each statement execute function private.limit_member_writes(50);

-- Following again within a week, or rating the same show again within a day, tells nobody twice, and a day's notices have an end.
create or replace function public.notify_on_follow()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (
    select 1 from public.notifications n
    where n.user_id = new.followed_id and n.actor_id = new.follower_id and n.type = 'follow' and n.created_at > now() - interval '7 days'
  ) or not private.spend_attempts('follow-notice-' || new.followed_id, new.follower_id::text, 1, 1) then
    return new;
  end if;
  insert into public.notifications (user_id, actor_id, actor_username, type)
  select new.followed_id, new.follower_id, u.username, 'follow'
  from public.users u
  where u.id = new.follower_id;
  return new;
end;
$$;

create or replace function public.notify_on_show_rating()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (select 1 from public.follows where followed_id = new.user_id)
    or not private.spend_attempts('rating-notice-' || new.show_id, new.user_id::text, 1, 1)
    or not private.spend_attempts('show-notices', new.user_id::text, 1, 60) then
    return new;
  end if;
  insert into public.notifications (user_id, actor_id, actor_username, type, show_id, show_name, show_poster_path, rating)
  select f.follower_id, new.user_id, u.username, 'show_rated', new.show_id, new.show_name, new.show_poster_path, new.rating
  from public.follows f
  join public.users u on u.id = new.user_id
  where f.followed_id = new.user_id
    and f.follower_id <> new.user_id;
  return new;
end;
$$;

create or replace function public.notify_on_show_finished()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  watched_count integer;
begin
  -- Renumbering seasons and importing a history move episodes rather than finishing shows.
  if current_setting('app.renumbering_seasons', true) = 'on' or current_setting('tvbox.importing', true) = 'on' then
    return new;
  end if;
  if coalesce(new.show_total_episodes, 0) <= 0 then
    return new;
  end if;

  select count(*) into watched_count
  from public.episode_watched
  where user_id = new.user_id and show_id = new.show_id;
  if watched_count < new.show_total_episodes then
    return new;
  end if;

  if exists (
    select 1 from public.notifications where actor_id = new.user_id and show_id = new.show_id and type = 'show_finished'
  ) or not exists (select 1 from public.follows where followed_id = new.user_id)
    or not private.spend_attempts('finish-notice-' || new.show_id, new.user_id::text, 1, 1)
    or not private.spend_attempts('show-notices', new.user_id::text, 1, 60) then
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

-- One member's reactions reach another's phone at most 20 times a day; the rest still show in the app.
create or replace function private.request_reaction_push()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  push_url text;
begin
  select decrypted_secret into push_url from vault.decrypted_secrets where name = 'reaction_push_url';
  if push_url is not null and new.user_id <> new.event_user_id
    and private.spend_attempts('reaction-push-' || new.event_user_id, new.user_id::text, 1, 20) then
    perform net.http_post(
      url := push_url,
      headers := jsonb_build_object('Content-Type', 'application/json'),
      body := jsonb_build_object('id', new.id)
    );
  end if;
  return new;
end
$$;

-- A handful of pictures per member, however many times one is changed.
create or replace function private.has_room_for_picture()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select count(*) < 20 from storage.objects
  where bucket_id = 'avatars' and (storage.foldername(name))[1] = private.current_app_user_id()::text
$$;
revoke all on function private.has_room_for_picture() from public, anon;
grant execute on function private.has_room_for_picture() to authenticated;

drop policy "Users upload their own avatar" on storage.objects;
create policy "Users upload their own avatar" on storage.objects for insert to authenticated
  with check (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = (select private.current_app_user_id())::text
    and (select private.has_room_for_picture())
  );
