-- Members read each other's name and picture, not which login is whose or when someone last looked at their notifications.
revoke select on public.users from authenticated;
grant select (
  id, email, username, first_name, last_name, preferred_name, full_name, avatar_path, created_at, profile_completed_at
) on public.users to authenticated;
