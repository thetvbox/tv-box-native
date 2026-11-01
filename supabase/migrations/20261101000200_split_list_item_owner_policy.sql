-- List owners' write rule covered reads too, so every read of list items was checked against two policies; it now covers writes only.

drop policy if exists "List owners change their items" on public.show_list_items;
drop policy if exists "List owners add items" on public.show_list_items;
drop policy if exists "List owners update items" on public.show_list_items;
drop policy if exists "List owners remove items" on public.show_list_items;
create policy "List owners add items" on public.show_list_items for insert to authenticated
  with check (exists (select 1 from public.show_lists l where l.id = list_id and l.user_id = (select private.current_app_user_id())));
create policy "List owners update items" on public.show_list_items for update to authenticated
  using (exists (select 1 from public.show_lists l where l.id = list_id and l.user_id = (select private.current_app_user_id())))
  with check (exists (select 1 from public.show_lists l where l.id = list_id and l.user_id = (select private.current_app_user_id())));
create policy "List owners remove items" on public.show_list_items for delete to authenticated
  using (exists (select 1 from public.show_lists l where l.id = list_id and l.user_id = (select private.current_app_user_id())));
