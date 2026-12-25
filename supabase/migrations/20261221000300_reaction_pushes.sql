-- Tells a member on their iPhone when a friend reacts to something they did, once per friend per thing, with an opt-out.
-- The words come from the server's own rows, never from the reactor, so a push can't carry text someone typed.

-- Members who turned reaction notifications off in Settings.
create table if not exists public.reaction_push_opt_outs (
  user_id uuid primary key references public.users(id) on delete cascade,
  created_at timestamptz not null default now()
);
alter table public.reaction_push_opt_outs enable row level security;
revoke all on public.reaction_push_opt_outs from anon;
grant select, insert, delete on public.reaction_push_opt_outs to authenticated;
create policy "Members read their reaction push choice" on public.reaction_push_opt_outs for select to authenticated
  using (user_id = (select private.current_app_user_id()));
create policy "Members turn reaction pushes off" on public.reaction_push_opt_outs for insert to authenticated
  with check (user_id = (select private.current_app_user_id()));
create policy "Members turn reaction pushes back on" on public.reaction_push_opt_outs for delete to authenticated
  using (user_id = (select private.current_app_user_id()));

-- Which friend was told about which entry, so taking a reaction back and leaving it again never pushes twice.
create table if not exists public.reaction_pushes (
  reactor_id uuid not null references public.users(id) on delete cascade,
  event_user_id uuid not null references public.users(id) on delete cascade,
  event_key text not null,
  sent_at timestamptz not null default now(),
  primary key (reactor_id, event_user_id, event_key)
);
alter table public.reaction_pushes enable row level security;
revoke all on public.reaction_pushes from anon, authenticated;
comment on table public.reaction_pushes is 'Server-only: written by the reaction-push function with the service role.';

-- The push for one new reaction: who reacted, with what, and on what, worded from the member's own rows; null when none is due.
create or replace function private.reaction_push(p_reaction_id uuid)
returns table (recipient_id uuid, reactor_id uuid, event_key text, reactor text, emoji text, about text)
language sql
stable
security definer
set search_path = ''
as $$
  select r.event_user_id, r.user_id, r.event_key, reactor.username, r.emoji,
    case
      when r.event_key like 'follow-%' then
        'you following @' || (select u.username from public.users u where u.id::text = substring(r.event_key from 8))
      when r.event_key like '%-season-%' then
        'your rating of Season ' || split_part(r.event_key, '-', 4) || ' of ' || (
          select s.show_name from public.season_ratings s
          where s.user_id = r.event_user_id and s.show_id = split_part(r.event_key, '-', 2)::integer
            and s.season_number = split_part(r.event_key, '-', 4)::integer
          limit 1)
      when exists (
        select 1 from public.show_ratings s
        where s.user_id = r.event_user_id and s.show_id = split_part(r.event_key, '-', 2)::integer
      ) then
        'your rating of ' || (
          select s.show_name from public.show_ratings s
          where s.user_id = r.event_user_id and s.show_id = split_part(r.event_key, '-', 2)::integer limit 1)
      else
        'you finishing ' || (
          select w.show_name from public.episode_watched w
          where w.user_id = r.event_user_id and w.show_id = split_part(r.event_key, '-', 2)::integer limit 1)
    end
  from public.activity_reactions r
  join public.users reactor on reactor.id = r.user_id
  where r.id = p_reaction_id
    and r.user_id <> r.event_user_id
    and reactor.username is not null
    and not exists (select 1 from public.reaction_push_opt_outs o where o.user_id = r.event_user_id)
    and not private.blocked_between(r.user_id, r.event_user_id)
    and not exists (
      select 1 from public.reaction_pushes p
      where p.reactor_id = r.user_id and p.event_user_id = r.event_user_id and p.event_key = r.event_key
    )
$$;
revoke all on function private.reaction_push(uuid) from public, anon, authenticated;
grant execute on function private.reaction_push(uuid) to service_role;

create or replace function public.reaction_push(p_reaction_id uuid)
returns table (recipient_id uuid, reactor_id uuid, event_key text, reactor text, emoji text, about text)
language sql
set search_path = ''
as $$ select * from private.reaction_push(p_reaction_id) $$;
revoke all on function public.reaction_push(uuid) from public, anon, authenticated;
grant execute on function public.reaction_push(uuid) to service_role;

-- Hands each new reaction to the reaction-push function once its address is in the vault.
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
  if push_url is not null and new.user_id <> new.event_user_id then
    perform net.http_post(
      url := push_url,
      headers := jsonb_build_object('Content-Type', 'application/json'),
      body := jsonb_build_object('id', new.id)
    );
  end if;
  return new;
end
$$;
revoke all on function private.request_reaction_push() from public, anon, authenticated;
drop trigger if exists request_reaction_push on public.activity_reactions;
create trigger request_reaction_push after insert on public.activity_reactions
  for each row execute function private.request_reaction_push();
