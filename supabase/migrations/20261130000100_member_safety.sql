-- Blocking and reporting members, and keeping slurs and explicit words out of names, as App Store guideline 1.2 asks of social apps.

create table public.blocks (
  blocker_id uuid not null references public.users (id) on delete cascade,
  blocked_id uuid not null references public.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  constraint blocks_not_self check (blocker_id <> blocked_id)
);
create index blocks_blocked_id_idx on public.blocks (blocked_id);

alter table public.blocks enable row level security;
revoke all on public.blocks from anon;
grant select, insert, delete on public.blocks to authenticated;
create policy "Members read their blocks" on public.blocks for select to authenticated
  using (blocker_id = (select public.current_app_user_id()));
create policy "Members block as themselves" on public.blocks for insert to authenticated
  with check (blocker_id = (select public.current_app_user_id()));
create policy "Members unblock as themselves" on public.blocks for delete to authenticated
  using (blocker_id = (select public.current_app_user_id()));

-- Whether either member has blocked the other; it reads past the blocks policy, which only shows members their own.
create function private.blocked_between(first_id uuid, second_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.blocks
    where (blocker_id = first_id and blocked_id = second_id) or (blocker_id = second_id and blocked_id = first_id)
  )
$$;
revoke all on function private.blocked_between(uuid, uuid) from public, anon;
grant execute on function private.blocked_between(uuid, uuid) to authenticated, service_role;

-- A block ends any follow between the two members, either way.
create function private.end_follows_on_block()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.follows
  where (follower_id = new.blocker_id and followed_id = new.blocked_id)
     or (follower_id = new.blocked_id and followed_id = new.blocker_id);
  return new;
end
$$;
revoke all on function private.end_follows_on_block() from public, anon, authenticated;
create trigger end_follows_on_block after insert on public.blocks
  for each row execute function private.end_follows_on_block();

drop policy "Members follow as themselves" on public.follows;
create policy "Members follow as themselves" on public.follows for insert to authenticated
  with check (follower_id = (select public.current_app_user_id()) and not private.blocked_between(follower_id, followed_id));

-- Reports land here for the developer to review; members can file them but never read them.
create table public.member_reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null default public.current_app_user_id() references public.users (id) on delete cascade,
  reported_id uuid not null references public.users (id) on delete cascade,
  reason text not null,
  details text,
  created_at timestamptz not null default now(),
  reviewed_at timestamptz,
  constraint member_reports_not_self check (reporter_id <> reported_id),
  constraint member_reports_reason check (reason in ('harassment', 'inappropriate', 'spam', 'other')),
  constraint member_reports_details_length check (char_length(details) <= 1000)
);
create index member_reports_open_idx on public.member_reports (created_at) where reviewed_at is null;

alter table public.member_reports enable row level security;
revoke all on public.member_reports from anon, authenticated;
grant insert (reported_id, reason, details) on public.member_reports to authenticated;
create policy "Members report as themselves" on public.member_reports for insert to authenticated
  with check (reporter_id = (select public.current_app_user_id()));

-- Whole words from a short list of slurs and explicit terms, ignoring case and the separators people use to sneak them past.
create function private.is_objectionable(value text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select coalesce(
    regexp_replace(lower(value), '[^a-z0-9]+', ' ', 'g') ~ ('\m(' || array_to_string(array[
      'anal', 'blowjob', 'boner', 'chink', 'cock', 'coon', 'cum', 'cunt', 'dyke', 'fag', 'faggot', 'fuck', 'fucker', 'fucking',
      'gook', 'handjob', 'jizz', 'kike', 'motherfucker', 'nazi', 'nigga', 'nigger', 'porn', 'pussy', 'rape', 'rapist', 'retard',
      'shemale', 'slut', 'spic', 'tranny', 'twat', 'wetback', 'whore'
    ], '|') || ')\M'),
    false
  )
$$;
revoke all on function private.is_objectionable(text) from public, anon;
grant execute on function private.is_objectionable(text) to authenticated, service_role;

create function private.reject_objectionable_names()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_table_name = 'users' then
    if private.is_objectionable(new.username) or private.is_objectionable(new.first_name) or private.is_objectionable(new.last_name)
       or private.is_objectionable(new.preferred_name) or private.is_objectionable(new.full_name) then
      raise exception using errcode = 'check_violation', message = 'objectionable_text';
    end if;
  elsif private.is_objectionable(new.name) or private.is_objectionable(new.description) then
    raise exception using errcode = 'check_violation', message = 'objectionable_text';
  end if;
  return new;
end
$$;
revoke all on function private.reject_objectionable_names() from public, anon, authenticated;
create trigger reject_objectionable_names before insert or update of username, first_name, last_name, preferred_name, full_name
  on public.users for each row execute function private.reject_objectionable_names();
create trigger reject_objectionable_names before insert or update of name, description
  on public.show_lists for each row execute function private.reject_objectionable_names();
