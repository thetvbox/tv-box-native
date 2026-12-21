-- Reactions on friends' activity, like Tapbacks in Messages: one emoji per member per thing someone did.
create table if not exists public.activity_reactions (
  id uuid primary key default gen_random_uuid(),
  event_user_id uuid not null references public.users(id) on delete cascade,
  event_key text not null check (event_key ~ '^(show-[0-9]+(-season-[0-9]+)?|follow-[0-9a-f-]{36})$'),
  user_id uuid not null references public.users(id) on delete cascade,
  emoji text not null check (emoji in ('❤️', '😂', '😮', '😢', '🔥', '👏')),
  created_at timestamptz not null default now(),
  unique (event_user_id, event_key, user_id)
);
create index if not exists activity_reactions_event_idx on public.activity_reactions (event_user_id, event_key);
create index if not exists activity_reactions_user_id_idx on public.activity_reactions (user_id);

alter table public.activity_reactions enable row level security;
revoke all on public.activity_reactions from anon;

-- Members see reactions unless a block stands between them and the reactor or the person reacted to.
create policy "Members read reactions" on public.activity_reactions for select to authenticated
  using (
    (select private.current_app_user_id()) is not null
    and not (user_id = any ((select private.blocked_member_ids())::uuid[]))
    and not (event_user_id = any ((select private.blocked_member_ids())::uuid[]))
  );
create policy "Members react as themselves" on public.activity_reactions for insert to authenticated
  with check (
    user_id = (select private.current_app_user_id())
    and not (event_user_id = any ((select private.blocked_member_ids())::uuid[]))
  );
create policy "Members change their reactions" on public.activity_reactions for update to authenticated
  using (user_id = (select private.current_app_user_id()))
  with check (user_id = (select private.current_app_user_id()));
create policy "Members take back their reactions" on public.activity_reactions for delete to authenticated
  using (user_id = (select private.current_app_user_id()));

grant select, insert, update, delete on public.activity_reactions to authenticated;

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'activity_reactions'
  ) then
    alter publication supabase_realtime add table public.activity_reactions;
  end if;
end $$;
