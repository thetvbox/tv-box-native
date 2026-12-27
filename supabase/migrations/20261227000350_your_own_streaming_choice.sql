-- Where a show streams for one member, in place of a single answer anyone could change for everybody.

create table public.streaming_choices (
  user_id uuid not null default public.current_app_user_id() references public.users (id) on delete cascade,
  show_id integer not null,
  provider_id integer,
  provider_name text not null check (char_length(provider_name) between 1 and 200),
  provider_logo_path text check (provider_logo_path ~ '^/[A-Za-z0-9_.-]{1,200}$'),
  updated_at timestamptz not null default now(),
  primary key (user_id, show_id)
);
alter table public.streaming_choices enable row level security;
revoke all on public.streaming_choices from public, anon, authenticated;
grant select, insert, update, delete on public.streaming_choices to authenticated;
create policy "Members keep their own streaming choices" on public.streaming_choices for all to authenticated
  using (user_id = (select private.current_app_user_id())) with check (user_id = (select private.current_app_user_id()));
create trigger limit_member_writes after insert on public.streaming_choices
  referencing new table as changed for each statement execute function private.limit_member_writes('500');

-- Whoever set a shared answer keeps it as their own.
insert into public.streaming_choices (user_id, show_id, provider_id, provider_name, provider_logo_path, updated_at)
select o.updated_by, o.show_id, o.provider_id, o.provider_name, o.provider_logo_path, coalesce(o.updated_at, now())
from public.show_streaming_overrides o
where o.updated_by is not null
on conflict do nothing;
