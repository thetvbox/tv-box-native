-- Profile pictures: small JPEGs only, each member's own folder, and nobody listing everyone's files.

update storage.buckets
set file_size_limit = 1048576, allowed_mime_types = array['image/jpeg']
where id = 'avatars';

-- A picture's address opens it without signing in, as a public bucket allows; this only let anyone list every member's files.
drop policy if exists "Avatars are publicly readable" on storage.objects;
drop policy if exists "Members see their own pictures" on storage.objects;
create policy "Members see their own pictures"
  on storage.objects for select to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select public.current_app_user_id())::text);

-- Nobody can wear another member's picture, or point theirs anywhere else on the web.
alter table public.users
  add constraint users_avatar_path_own
  check (avatar_path is null or avatar_path ~ ('^' || id::text || '/[0-9a-f-]{36}\.jpg$'));
