-- Asking to follow someone, answering, and finding people by name, so nobody has to be listed to be found.
-- Requests have a table of their own: a row in follows still always means someone was let in.

create table public.follow_requests (
  asker_id uuid not null references public.users (id) on delete cascade,
  asked_id uuid not null references public.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  withdrawn_at timestamptz,
  answered_at timestamptz,
  accepted boolean,
  noticed_at timestamptz,
  primary key (asker_id, asked_id),
  constraint follow_requests_not_self check (asker_id <> asked_id)
);
create index follow_requests_waiting_idx on public.follow_requests (asked_id, created_at desc)
  where withdrawn_at is null and answered_at is null;
alter table public.follow_requests enable row level security;
revoke all on public.follow_requests from public, anon, authenticated;
comment on table public.follow_requests is 'Read and changed only through functions, so nobody can tell that they were declined.';

-- Two more kinds of notice, kept from versions of the app and pages of the website that can't read them.
alter table public.notifications drop constraint notifications_type_check;
alter table public.notifications add constraint notifications_type_check
  check (type in ('follow', 'show_finished', 'show_rated', 'follow_request', 'follow_accepted'));

create or replace function private.reads_every_notice()
returns boolean
language sql
stable
set search_path = ''
as $$
  select coalesce(nullif(current_setting('request.headers', true), '')::jsonb ? 'x-tvbox-notices', false)
$$;
revoke all on function private.reads_every_notice() from public, anon;
grant execute on function private.reads_every_notice() to authenticated, service_role;

create policy "Older versions see only the notices they know" on public.notifications as restrictive for all to authenticated
  using (type in ('follow', 'show_finished', 'show_rated') or (select private.reads_every_notice()));

-- The website's own push words cover only the first three kinds.
drop trigger trg_send_push_on_notification on public.notifications;
create trigger trg_send_push_on_notification after insert on public.notifications
  for each row when (new.type in ('follow', 'show_finished', 'show_rated')) execute function public.send_push_on_notification();

-- Letting someone in isn't news to whoever did it.
create or replace function public.notify_on_follow()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if current_setting('tvbox.accepting', true) = 'on' then
    return new;
  end if;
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

-- The signed-in member, or a refusal when nobody is.
create or replace function private.member_or_refuse()
returns uuid
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me uuid := private.current_app_user_id();
begin
  if me is null then
    raise exception 'Sign in first.' using errcode = '42501';
  end if;
  return me;
end;
$$;
revoke all on function private.member_or_refuse() from public, anon, authenticated;

-- Follows someone open to anyone at once, and asks everyone else; the answer says which.
create or replace function private.ask_to_follow(p_member uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.member_or_refuse();
  target public.users;
  tells boolean;
begin
  select * into target from public.users where id = p_member;
  if target.id is null or target.id = me or private.blocked_between(me, target.id) then
    raise exception 'No one found.' using errcode = 'P0002';
  end if;
  if exists (select 1 from public.follows where follower_id = me and followed_id = target.id) then
    return 'following';
  end if;
  if not private.spend_attempts('follow-request', me::text, 1, 30) then
    raise exception 'That''s a lot for one day. Try again tomorrow.' using errcode = '53400';
  end if;
  if target.is_open then
    insert into public.follows (follower_id, followed_id) values (me, target.id) on conflict do nothing;
    delete from public.follow_requests where asker_id = me and asked_id = target.id;
    return 'following';
  end if;

  insert into public.follow_requests as r (asker_id, asked_id) values (me, target.id)
  on conflict (asker_id, asked_id) do update
    set created_at = now(), withdrawn_at = null, answered_at = null, accepted = null
    where r.withdrawn_at is not null or r.accepted;
  update public.follow_requests set noticed_at = now()
  where asker_id = me and asked_id = target.id and answered_at is null
    and (noticed_at is null or noticed_at < now() - interval '7 days')
  returning true into tells;
  if tells then
    insert into public.notifications (user_id, actor_id, actor_username, type)
    select target.id, me, u.username, 'follow_request' from public.users u where u.id = me;
  end if;
  return 'requested';
end;
$$;

create or replace function private.take_back_follow_request(p_member uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.member_or_refuse();
begin
  update public.follow_requests set withdrawn_at = now() where asker_id = me and asked_id = p_member and withdrawn_at is null;
  delete from public.notifications where user_id = p_member and actor_id = me and type = 'follow_request';
end;
$$;

-- Lets someone in or turns them down, and says whether there was anything to answer.
create or replace function private.answer_follow_request(p_member uuid, p_accept boolean)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.member_or_refuse();
begin
  update public.follow_requests set answered_at = now(), accepted = p_accept
  where asker_id = p_member and asked_id = me and withdrawn_at is null and answered_at is null;
  if not found then
    return false;
  end if;
  delete from public.notifications where user_id = me and actor_id = p_member and type = 'follow_request';
  if p_accept then
    perform set_config('tvbox.accepting', 'on', true);
    insert into public.follows (follower_id, followed_id) values (p_member, me) on conflict do nothing;
    perform set_config('tvbox.accepting', '', true);
    insert into public.notifications (user_id, actor_id, actor_username, type)
    select p_member, me, u.username, 'follow_accepted' from public.users u where u.id = me;
  end if;
  return true;
end;
$$;

create or replace function private.remove_follower(p_member uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.member_or_refuse();
begin
  delete from public.follows where follower_id = p_member and followed_id = me;
  delete from public.follow_requests where asker_id = p_member and asked_id = me;
end;
$$;

-- A block ends requests as well as follows, either way.
create or replace function private.end_follows_on_block()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.follows
  where (follower_id = new.blocker_id and followed_id = new.blocked_id)
     or (follower_id = new.blocked_id and followed_id = new.blocker_id);
  delete from public.follow_requests
  where (asker_id = new.blocker_id and asked_id = new.blocked_id)
     or (asker_id = new.blocked_id and asked_id = new.blocker_id);
  delete from public.notifications
  where type in ('follow_request', 'follow_accepted')
    and ((user_id = new.blocker_id and actor_id = new.blocked_id) or (user_id = new.blocked_id and actor_id = new.blocker_id));
  return new;
end
$$;

-- What anyone may know of anyone: a picture, the name they show, and a username. Never a last name.
create type public.member_card as (id uuid, username text, preferred_name text, avatar_path text);
create or replace function private.card_of(u public.users)
returns public.member_card
language sql
immutable
set search_path = ''
as $$
  select row(u.id, u.username, coalesce(nullif(u.preferred_name, ''), nullif(u.first_name, '')), u.avatar_path)::public.member_card
$$;
revoke all on function private.card_of(public.users) from public, anon, authenticated;

-- People waiting for the member's answer, newest first.
create or replace function private.requests_to_follow_me()
returns setof public.member_card
language sql
stable
security definer
set search_path = ''
as $$
  select (private.card_of(u)).*
  from public.follow_requests r
  join public.users u on u.id = r.asker_id
  where r.asked_id = private.member_or_refuse() and r.withdrawn_at is null and r.answered_at is null
  order by r.created_at desc
  limit 200
$$;

-- Who the member has asked; someone who declined looks the same as someone who hasn't answered.
create or replace function private.people_i_asked_to_follow()
returns setof uuid
language sql
stable
security definer
set search_path = ''
as $$
  select r.asked_id
  from public.follow_requests r
  where r.asker_id = private.member_or_refuse() and r.withdrawn_at is null and r.accepted is not true
$$;

-- Up to 20 people whose username or shown name starts with what was typed, an exact username first.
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
      where u.is_findable and u.id <> me and not (u.id = any (private.blocked_member_ids()))
    ) found
    where found.handle like pattern
      or lower((found.card).preferred_name) like pattern
      or lower((found.card).preferred_name) like '% ' || pattern
    order by found.handle = typed desc, found.handle like pattern desc, found.handle
    limit 20;
end;
$$;

-- One person by username, as a shared link or a notification opens them, with how many follow them and how many they follow.
create or replace function private.member_profile(p_username text)
returns table (id uuid, username text, preferred_name text, avatar_path text, can_see boolean, followers integer, following integer)
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.member_or_refuse();
begin
  if not private.spend_attempts('open-profile', me::text, 1, 1000) then
    raise exception 'That''s a lot for one day. Try again tomorrow.' using errcode = '53400';
  end if;
  return query
    select (private.card_of(u)).*, u.id = any (private.members_i_can_see()),
      (select count(*)::integer from public.follows f where f.followed_id = u.id),
      (select count(*)::integer from public.follows f where f.follower_id = u.id)
    from public.users u
    where lower(u.username) = lower(p_username)
      and not exists (select 1 from public.blocks b where b.blocker_id = u.id and b.blocked_id = me);
end;
$$;

-- Someone's followers or who they follow, for the people who can see them.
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
  where p_member = any (private.members_i_can_see())
    and p_member = case when p_followers then f.followed_id else f.follower_id end
    and not (u.id = any (private.blocked_member_ids()))
  order by f.created_at desc
  limit 1000
$$;

create function public.ask_to_follow(p_member uuid) returns text
  language sql set search_path = '' as $$ select private.ask_to_follow(p_member) $$;
create function public.take_back_follow_request(p_member uuid) returns void
  language sql set search_path = '' as $$ select private.take_back_follow_request(p_member) $$;
create function public.answer_follow_request(p_member uuid, p_accept boolean) returns boolean
  language sql set search_path = '' as $$ select private.answer_follow_request(p_member, p_accept) $$;
create function public.remove_follower(p_member uuid) returns void
  language sql set search_path = '' as $$ select private.remove_follower(p_member) $$;
create function public.requests_to_follow_me() returns setof public.member_card
  language sql stable set search_path = '' as $$ select * from private.requests_to_follow_me() $$;
create function public.people_i_asked_to_follow() returns setof uuid
  language sql stable set search_path = '' as $$ select * from private.people_i_asked_to_follow() $$;
create function public.find_members(p_query text) returns setof public.member_card
  language sql set search_path = '' as $$ select * from private.find_members(p_query) $$;
create function public.member_profile(p_username text)
  returns table (id uuid, username text, preferred_name text, avatar_path text, can_see boolean, followers integer, following integer)
  language sql set search_path = '' as $$ select * from private.member_profile(p_username) $$;
create function public.follow_list(p_member uuid, p_followers boolean) returns setof public.member_card
  language sql stable set search_path = '' as $$ select * from private.follow_list(p_member, p_followers) $$;

do $$
declare
  f regprocedure;
begin
  for f in
    select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname in ('public', 'private') and p.proname in (
      'ask_to_follow', 'take_back_follow_request', 'answer_follow_request', 'remove_follower', 'requests_to_follow_me',
      'people_i_asked_to_follow', 'find_members', 'member_profile', 'follow_list')
  loop
    execute format('revoke all on function %s from public, anon', f);
    execute format('grant execute on function %s to authenticated', f);
  end loop;
end $$;
