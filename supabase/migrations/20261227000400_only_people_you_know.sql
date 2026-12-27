-- The day 1.4 comes out: members stop being listed to each other, and following someone means asking unless they're open to anyone.

-- Everyone whose name the member may read outright: who they can see, who follows them, either side of a request, and who they blocked.
create or replace function private.members_i_know()
returns uuid[]
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(array_agg(known.id), '{}'::uuid[])
  from (select private.current_app_user_id() as me, private.blocked_member_ids() as blocked) caller
  cross join lateral (
    select seen.id, false as kept from unnest(private.members_i_can_see()) as seen (id)
    union select f.follower_id, false from public.follows f where f.followed_id = caller.me
    union select r.asked_id, false from public.follow_requests r where r.asker_id = caller.me and r.withdrawn_at is null
    union select r.asker_id, false from public.follow_requests r
      where r.asked_id = caller.me and r.withdrawn_at is null and r.answered_at is null
    union select b.blocked_id, true from public.blocks b where b.blocker_id = caller.me
  ) known
  where caller.me is not null and (known.kept or not (known.id = any (caller.blocked)))
$$;
revoke all on function private.members_i_know() from public, anon;
grant execute on function private.members_i_know() to authenticated, service_role;

drop policy "Members read users" on public.users;
create policy "Members read users" on public.users for select to authenticated
  using (auth_user_id = (select auth.uid()) or id = any ((select private.members_i_know())::uuid[]));

drop policy "Members read follows" on public.follows;
create policy "Members read follows" on public.follows for select to authenticated
  using (
    (follower_id = any ((select private.members_i_can_see())::uuid[]) or followed_id = any ((select private.members_i_can_see())::uuid[]))
    and not (follower_id = any ((select private.blocked_member_ids())::uuid[]))
    and not (followed_id = any ((select private.blocked_member_ids())::uuid[]))
  );

create or replace function private.is_open_member(p_member uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.users where id = p_member and is_open)
$$;
revoke all on function private.is_open_member(uuid) from public, anon;
grant execute on function private.is_open_member(uuid) to authenticated, service_role;

drop policy "Members follow as themselves" on public.follows;
create policy "Members follow as themselves" on public.follows for insert to authenticated
  with check (
    follower_id = (select private.current_app_user_id())
    and private.is_open_member(followed_id)
    and not private.blocked_between(follower_id, followed_id)
  );

-- Where a show streams is each member's own choice from 1.4 on, so only moderators still change the one everybody shares.
drop policy "Members set streaming overrides" on public.show_streaming_overrides;
drop policy "Members correct streaming overrides" on public.show_streaming_overrides;
drop policy "Members clear streaming overrides" on public.show_streaming_overrides;
create policy "Moderators change shared streaming overrides" on public.show_streaming_overrides for all to authenticated
  using ((select private.is_moderator())) with check ((select private.is_moderator()));
