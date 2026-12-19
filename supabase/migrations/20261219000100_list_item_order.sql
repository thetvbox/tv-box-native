-- List owners put their shows in their own order: items carry a position, newest unordered ones first, set in one call.
alter table public.show_list_items add column if not exists position integer;

create index if not exists show_list_items_list_position_idx on public.show_list_items (list_id, position);

-- Numbers the list's shows in the order given; the update runs as the caller, so only the list's owner can change it.
create or replace function public.reorder_list_items(p_list_id uuid, p_show_ids integer[])
returns void
language sql
security invoker
set search_path = ''
as $$
  update public.show_list_items as item
  set position = ordered.place - 1
  from unnest(p_show_ids) with ordinality as ordered(show_id, place)
  where item.list_id = p_list_id and item.show_id = ordered.show_id;
$$;

revoke all on function public.reorder_list_items(uuid, integer[]) from public, anon;
grant execute on function public.reorder_list_items(uuid, integer[]) to authenticated;
