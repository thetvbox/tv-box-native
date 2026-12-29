-- Who someone may see, worked out once a request: Postgres had folded the caller into each row, asking again who they are for every one.

create or replace function private.blocked_member_ids()
returns uuid[]
language sql
stable
security definer
set search_path = ''
as $$
  with caller as materialized (select private.current_app_user_id() as me)
  select coalesce(array_agg(case when b.blocker_id = caller.me then b.blocked_id else b.blocker_id end), '{}'::uuid[])
  from caller
  join public.blocks b on b.blocker_id = caller.me or b.blocked_id = caller.me
$$;

create or replace function private.members_i_can_see()
returns uuid[]
language sql
stable
security definer
set search_path = ''
as $$
  with caller as materialized (select private.current_app_user_id() as me, private.blocked_member_ids() as blocked),
  seen as (
    select caller.me as id from caller
    union select f.followed_id from public.follows f join caller on f.follower_id = caller.me
    union select u.id from public.users u where u.is_open
  )
  select coalesce(array_agg(seen.id), '{}'::uuid[])
  from seen cross join caller
  where caller.me is not null and not (seen.id = any (caller.blocked))
$$;

create or replace function private.members_i_know()
returns uuid[]
language sql
stable
security definer
set search_path = ''
as $$
  with caller as materialized (
    select private.current_app_user_id() as me, private.blocked_member_ids() as blocked, private.members_i_can_see() as seen
  ),
  known as (
    select unnest(caller.seen) as id, false as kept from caller
    union select f.follower_id, false from public.follows f join caller on f.followed_id = caller.me
    union select r.asked_id, false from public.follow_requests r join caller on r.asker_id = caller.me where r.withdrawn_at is null
    union select r.asker_id, false from public.follow_requests r join caller on r.asked_id = caller.me
      where r.withdrawn_at is null and r.answered_at is null
    union select b.blocked_id, true from public.blocks b join caller on b.blocker_id = caller.me
  )
  select coalesce(array_agg(known.id), '{}'::uuid[])
  from known cross join caller
  where caller.me is not null and (known.kept or not (known.id = any (caller.blocked)))
$$;

-- Searching for people and opening a follow list ask who's blocked once too, not for every member.
create or replace function private.find_members(p_query text)
returns setof public.member_card
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.member_or_refuse();
  typed text := lower(ltrim(btrim(coalesce(p_query, '')), '@'));
  pattern text := replace(replace(replace(typed, '\', '\\'), '%', '\%'), '_', '\_') || '%';
begin
  if char_length(typed) not between 2 and 50 then
    return;
  end if;
  if not private.spend_attempts('find-members', me::text, 1, 500) then
    raise exception 'That''s a lot of searching for one day. Try again tomorrow.' using errcode = '53400';
  end if;
  return query
    select (found.card).*
    from (
      select private.card_of(u) as card, lower(u.username) as handle
      from public.users u
      where u.is_findable and u.id <> me and not (u.id = any ((select private.blocked_member_ids())::uuid[]))
    ) found
    where found.handle like pattern
      or lower((found.card).preferred_name) like pattern
      or lower((found.card).preferred_name) like '% ' || pattern
    order by found.handle = typed desc, found.handle like pattern desc, found.handle
    limit 20;
end;
$$;

create or replace function private.follow_list(p_member uuid, p_followers boolean)
returns setof public.member_card
language sql
stable
security definer
set search_path = ''
as $$
  select (private.card_of(u)).*
  from public.follows f
  join public.users u on u.id = case when p_followers then f.follower_id else f.followed_id end
  where p_member = any ((select private.members_i_can_see())::uuid[])
    and p_member = case when p_followers then f.followed_id else f.follower_id end
    and not (u.id = any ((select private.blocked_member_ids())::uuid[]))
  order by f.created_at desc
  limit 1000
$$;

-- Deleting an account finds the pushes about its entries without reading them all.
create index if not exists reaction_pushes_event_user_id_idx on public.reaction_pushes (event_user_id);
