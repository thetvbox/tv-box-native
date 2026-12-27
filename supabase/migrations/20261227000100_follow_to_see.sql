-- What someone watches, rates, and lists is read only by them, the people following them, and anyone at all if they chose that.

alter table public.users
  add column if not exists is_open boolean not null default false,
  add column if not exists is_findable boolean not null default true;
comment on column public.users.is_open is 'Whether anyone in TV Box can follow them and see what they watch, without being approved.';
comment on column public.users.is_findable is 'Whether searching for people finds them.';
grant select (is_open, is_findable), update (is_open, is_findable) on public.users to authenticated;
create index if not exists users_open_idx on public.users (id) where is_open;

-- Everyone whose shows the signed-in member can see, worked out once for a whole query.
create or replace function private.members_i_can_see()
returns uuid[]
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(array_agg(seen.id), '{}'::uuid[])
  from (select private.current_app_user_id() as me, private.blocked_member_ids() as blocked) caller
  cross join lateral (
    select caller.me as id
    union select f.followed_id from public.follows f where f.follower_id = caller.me
    union select u.id from public.users u where u.is_open
  ) seen
  where caller.me is not null and not (seen.id = any (caller.blocked))
$$;
revoke all on function private.members_i_can_see() from public, anon;
grant execute on function private.members_i_can_see() to authenticated, service_role;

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
      'using (user_id = any ((select private.members_i_can_see())::uuid[]))', t);
  end loop;
end $$;

-- Reactions show on what someone can see, from people they can see, and everyone sees who reacted to their own.
drop policy "Members read reactions" on public.activity_reactions;
create policy "Members read reactions" on public.activity_reactions for select to authenticated
  using (
    (event_user_id = (select private.current_app_user_id()) and not (user_id = any ((select private.blocked_member_ids())::uuid[])))
    or (event_user_id = any ((select private.members_i_can_see())::uuid[])
      and user_id = any ((select private.members_i_can_see())::uuid[]))
  );
drop policy "Members react as themselves" on public.activity_reactions;
create policy "Members react as themselves" on public.activity_reactions for insert to authenticated
  with check (
    user_id = (select private.current_app_user_id())
    and event_user_id = any ((select private.members_i_can_see())::uuid[])
  );
