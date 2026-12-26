-- New season numbering rewrites everyone's history, so only a moderator's is taken; anyone else's is quietly passed over.
create or replace function private.is_moderator()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.moderators where user_id = private.current_app_user_id())
$$;
revoke all on function private.is_moderator() from public, anon;
grant execute on function private.is_moderator() to authenticated;
create or replace function public.record_season_splits(p_show_id integer, p_splits jsonb)
returns void
language sql
set search_path = ''
as $$
  select private.record_season_splits(p_show_id, p_splits) where private.is_moderator()
$$;

-- Web pushes go only to browsers' own push services, so nobody can point the server at an address of their choosing.
alter table public.push_subscriptions add constraint push_subscriptions_endpoint_known check (
  char_length(endpoint) <= 1000
  and endpoint ~ '^https://([a-z0-9-]+\.)*(push\.apple\.com|fcm\.googleapis\.com|push\.services\.mozilla\.com|notify\.windows\.com)/'
);
alter table public.push_subscriptions add constraint push_subscriptions_keys_length
  check (char_length(p256dh) <= 200 and char_length(auth) <= 100);

-- Names and usernames stay the size and shape the apps already keep them to.
alter table public.users add constraint users_username_shape check (username ~ '^[a-zA-Z0-9_]{3,20}$');
alter table public.users add constraint users_names_length check (
  char_length(first_name) <= 100 and char_length(last_name) <= 100
  and char_length(preferred_name) <= 100 and char_length(full_name) <= 210
);
alter table public.show_lists add constraint show_lists_text_length
  check (char_length(name) <= 200 and char_length(description) <= 2000);
alter table public.personal_access_tokens add constraint personal_access_tokens_text_length
  check (char_length(label) <= 100 and token_hash ~ '^[0-9a-f]{64}$');
alter table public.show_streaming_overrides add constraint show_streaming_overrides_text_shape
  check (char_length(provider_name) <= 100 and provider_logo_path ~ '^/[A-Za-z0-9_.-]{1,200}$');

do $$
declare
  target record;
begin
  for target in
    select table_name from information_schema.columns
    where table_schema = 'public' and column_name = 'show_poster_path'
      and table_name in (select tablename from pg_tables where schemaname = 'public')
  loop
    execute format(
      'alter table public.%I add constraint %I check (char_length(show_name) <= 500 and show_poster_path ~ %L)',
      target.table_name, target.table_name || '_show_text', '^/[A-Za-z0-9_.-]{1,200}$');
  end loop;
end $$;
alter table public.episode_watched add constraint episode_watched_episode_name_length check (char_length(episode_name) <= 500);
alter table public.episode_ratings add constraint episode_ratings_episode_name_length check (char_length(episode_name) <= 500);
alter table public.season_ratings add constraint season_ratings_season_name_length check (char_length(season_name) <= 500);

-- Members keep only what the apps use: nobody can empty a table, and nothing server-only is granted, even though the rules block it.
revoke all on public.webauthn_challenges, public.webauthn_credentials from anon, authenticated;
revoke insert, update, delete on public.user_auth_links from authenticated;
revoke insert, update on public.apns_devices, public.push_subscriptions from authenticated;
revoke insert, update, delete on public.episode_watched_show_summary, public.episode_watched_undated_summary from authenticated;
revoke truncate, references, trigger on all tables in schema public from anon, authenticated;
revoke update on public.users from authenticated;
grant update (username, first_name, last_name, preferred_name, full_name, avatar_path, profile_completed_at, notifications_seen_at, auth_user_id, email)
  on public.users to authenticated;
revoke execute on function public.username_available(text), public.season_splits_for(integer),
  public.season_split_to_display(jsonb, integer, integer), public.season_split_to_tmdb(jsonb, integer, integer) from public, anon;
revoke execute on function private.username_available(text) from public, anon;
grant execute on function public.username_available(text), private.username_available(text), public.season_splits_for(integer),
  public.season_split_to_display(jsonb, integer, integer), public.season_split_to_tmdb(jsonb, integer, integer) to authenticated, service_role;

-- Anything made later starts closed instead of open to everyone.
alter default privileges for role postgres in schema public revoke all on tables from anon, authenticated;
alter default privileges for role postgres in schema public revoke all on sequences from anon, authenticated;
alter default privileges for role postgres in schema public revoke execute on functions from public, anon, authenticated;
alter default privileges for role postgres revoke execute on functions from public;
