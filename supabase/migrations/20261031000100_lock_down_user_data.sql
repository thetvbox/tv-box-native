-- Members (signed-in people with an account) read the group's activity and change only their own rows.

-- New accounts from the API need a redeemed invite.
drop trigger if exists trg_require_invite_for_new_account on public.users;
create trigger trg_require_invite_for_new_account
  before insert on public.users
  for each row execute function public.require_invite_for_new_account();

-- Drops every policy on a table.
create or replace function pg_temp.drop_policies(target regclass)
returns void
language plpgsql
as $$
declare
  policy_name text;
begin
  for policy_name in select polname from pg_policy where polrelid = target loop
    execute format('drop policy %I on %s', policy_name, target);
  end loop;
end;
$$;

-- Tables whose rows belong to user_id and whose contents every member can see.
do $$
declare
  t text;
begin
  foreach t in array array[
    'episode_ratings', 'episode_watched', 'season_ratings', 'show_dropped', 'show_lists', 'show_ratings',
    'show_rewatches', 'show_started', 'show_watching_dismissed', 'watchlist'
  ] loop
    perform pg_temp.drop_policies(format('public.%I', t)::regclass);
    execute format('revoke all on public.%I from anon', t);
    execute format(
      'create policy "Members read %1$s" on public.%1$I for select to authenticated using ((select public.current_app_user_id()) is not null)', t);
    execute format(
      'create policy "Owners add %1$s" on public.%1$I for insert to authenticated with check (user_id = (select public.current_app_user_id()))', t);
    execute format(
      'create policy "Owners change %1$s" on public.%1$I for update to authenticated '
      'using (user_id = (select public.current_app_user_id())) with check (user_id = (select public.current_app_user_id()))', t);
    execute format(
      'create policy "Owners remove %1$s" on public.%1$I for delete to authenticated using (user_id = (select public.current_app_user_id()))', t);
  end loop;
end $$;

-- Tables only their owner may see: push targets and the notifications sent to them.
do $$
declare
  t text;
begin
  foreach t in array array['expo_push_tokens', 'push_subscriptions', 'notifications'] loop
    perform pg_temp.drop_policies(format('public.%I', t)::regclass);
    execute format('revoke all on public.%I from anon', t);
    execute format(
      'create policy "Owners manage %1$s" on public.%1$I for all to authenticated '
      'using (user_id = (select public.current_app_user_id())) with check (user_id = (select public.current_app_user_id()))', t);
  end loop;
end $$;

select pg_temp.drop_policies('public.follows');
revoke all on public.follows from anon;
create policy "Members read follows" on public.follows for select to authenticated
  using ((select public.current_app_user_id()) is not null);
create policy "Members follow as themselves" on public.follows for insert to authenticated
  with check (follower_id = (select public.current_app_user_id()));
create policy "Members unfollow as themselves" on public.follows for delete to authenticated
  using (follower_id = (select public.current_app_user_id()));

select pg_temp.drop_policies('public.show_list_items');
revoke all on public.show_list_items from anon;
create policy "Members read list items" on public.show_list_items for select to authenticated
  using ((select public.current_app_user_id()) is not null);
create policy "List owners change their items" on public.show_list_items for all to authenticated
  using (exists (select 1 from public.show_lists l where l.id = list_id and l.user_id = (select public.current_app_user_id())))
  with check (exists (select 1 from public.show_lists l where l.id = list_id and l.user_id = (select public.current_app_user_id())));

select pg_temp.drop_policies('public.show_streaming_overrides');
revoke all on public.show_streaming_overrides from anon;
create policy "Members read streaming overrides" on public.show_streaming_overrides for select to authenticated
  using ((select public.current_app_user_id()) is not null);
create policy "Members set streaming overrides" on public.show_streaming_overrides for insert to authenticated
  with check (updated_by = (select public.current_app_user_id()));
create policy "Members correct streaming overrides" on public.show_streaming_overrides for update to authenticated
  using ((select public.current_app_user_id()) is not null) with check (updated_by = (select public.current_app_user_id()));
create policy "Members clear streaming overrides" on public.show_streaming_overrides for delete to authenticated
  using ((select public.current_app_user_id()) is not null);

drop policy if exists "Anyone can register a user" on public.users;
drop policy if exists "Anyone can read users" on public.users;
drop policy if exists "Users can update their own row" on public.users;
drop policy if exists "Members read users" on public.users;
drop policy if exists "Invited logins create their own account" on public.users;
create policy "Members read users" on public.users for select to authenticated
  using (auth_user_id = (select auth.uid()) or (select public.current_app_user_id()) is not null);
create policy "Invited logins create their own account" on public.users for insert to authenticated
  with check (auth_user_id = (select auth.uid()));
revoke all on public.users from anon;
