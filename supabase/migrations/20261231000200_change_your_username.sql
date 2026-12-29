-- A username can be changed. For 30 days the old one keeps opening the same profile, and nobody else can take it.
create table private.former_usernames (
  username text primary key,
  user_id uuid not null references public.users (id) on delete cascade,
  let_go_at timestamptz not null default now()
);
create index former_usernames_user_id_idx on private.former_usernames (user_id);
alter table private.former_usernames enable row level security;
revoke all on private.former_usernames from public, anon, authenticated;

select cron.schedule('forget-former-usernames', '40 5 * * *',
  $$delete from private.former_usernames where let_go_at < now() - interval '30 days'$$);

-- Who let this username go within the 30 days, or nobody.
create or replace function private.former_owner(p_username text)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select user_id from private.former_usernames
  where username = lower(p_username) and let_go_at > now() - interval '30 days'
$$;
revoke all on function private.former_owner(text) from public, anon, authenticated;

create or replace function private.keep_former_username()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if private.former_owner(new.username) <> new.id then
    raise exception 'duplicate key value: this username was let go too recently' using errcode = '23505';
  end if;
  if tg_op = 'UPDATE' then
    if coalesce(auth.role(), '') = 'authenticated' and not private.spend_attempts('username-change', new.id::text, 1, 5) then
      raise exception 'That''s a lot for one day. Try again tomorrow.' using errcode = '53400';
    end if;
    if lower(new.username) <> lower(old.username) then
      insert into private.former_usernames (username, user_id) values (lower(old.username), old.id)
      on conflict (username) do update set user_id = excluded.user_id, let_go_at = excluded.let_go_at;
    end if;
    update public.notifications set actor_username = new.username where actor_id = new.id;
  end if;
  delete from private.former_usernames where username = lower(new.username);
  return new;
end;
$$;
revoke all on function private.keep_former_username() from public, anon, authenticated;

create trigger keep_former_username_on_insert before insert on public.users
  for each row execute function private.keep_former_username();
create trigger keep_former_username_on_change before update of username on public.users
  for each row when (new.username is distinct from old.username) execute function private.keep_former_username();

create or replace function private.username_available(candidate text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select candidate ~ '^[a-zA-Z0-9_]{3,20}$'
    and not exists (select 1 from public.users where lower(username) = lower(candidate))
    and coalesce(private.former_owner(candidate) = private.current_app_user_id(), private.former_owner(candidate) is null)
$$;

-- A link shared before a change still opens the same person for those 30 days.
create or replace function private.member_profile(p_username text)
returns table (id uuid, username text, preferred_name text, avatar_path text, can_see boolean, followers integer, following integer)
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := private.member_or_refuse();
  target uuid;
begin
  if not private.spend_attempts('open-profile', me::text, 1, 1000) then
    raise exception 'That''s a lot for one day. Try again tomorrow.' using errcode = '53400';
  end if;
  select coalesce(
    (select u.id from public.users u where lower(u.username) = lower(p_username)),
    private.former_owner(p_username)
  ) into target;
  return query
    select (private.card_of(u)).*, u.id = any (private.members_i_can_see()),
      (select count(*)::integer from public.follows f where f.followed_id = u.id),
      (select count(*)::integer from public.follows f where f.follower_id = u.id)
    from public.users u
    where u.id = target
      and not exists (select 1 from public.blocks b where b.blocker_id = u.id and b.blocked_id = me);
end;
$$;
