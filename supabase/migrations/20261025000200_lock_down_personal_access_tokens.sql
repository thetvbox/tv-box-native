-- Only a signed-in owner can create, list, or revoke their own tokens; the Edge Functions validate with the service role.
drop policy if exists "Anyone can read personal access tokens" on public.personal_access_tokens;
drop policy if exists "Anyone can create a personal access token" on public.personal_access_tokens;
drop policy if exists "Anyone can delete personal access tokens" on public.personal_access_tokens;

revoke all on public.personal_access_tokens from anon;

drop policy if exists "Owners read their personal access tokens" on public.personal_access_tokens;
create policy "Owners read their personal access tokens"
  on public.personal_access_tokens for select to authenticated
  using (user_id = public.current_app_user_id());

drop policy if exists "Owners create their personal access tokens" on public.personal_access_tokens;
create policy "Owners create their personal access tokens"
  on public.personal_access_tokens for insert to authenticated
  with check (user_id = public.current_app_user_id());

drop policy if exists "Owners revoke their personal access tokens" on public.personal_access_tokens;
create policy "Owners revoke their personal access tokens"
  on public.personal_access_tokens for delete to authenticated
  using (user_id = public.current_app_user_id());
