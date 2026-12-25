-- Profile pictures: what the bucket takes, who sees its files, and where a member's picture can point.
begin;

do $$
begin
  if not exists (
    select 1 from storage.buckets
    where id = 'avatars' and public and file_size_limit = 1048576 and allowed_mime_types = array['image/jpeg']
  ) then
    raise exception 'FAIL the pictures bucket should take only JPEGs up to 1 MB';
  end if;
  raise notice 'PASS the bucket takes only small JPEGs';
end $$;

insert into auth.users (id, aud, role, email) values
  ('00000000-0000-0000-0000-0000000009a1', 'authenticated', 'authenticated', 'pictured@test.dev');
insert into public.users (id, email, username) values
  ('00000000-0000-0000-0000-0000000009b1', 'pictured@test.dev', 'pictured'),
  ('00000000-0000-0000-0000-0000000009b2', 'other-pictured@test.dev', 'other_pictured');
insert into public.user_auth_links (auth_user_id, user_id, provider) values
  ('00000000-0000-0000-0000-0000000009a1', '00000000-0000-0000-0000-0000000009b1', 'email');
insert into storage.objects (bucket_id, name) values
  ('avatars', '00000000-0000-0000-0000-0000000009b1/mine.jpg'),
  ('avatars', '00000000-0000-0000-0000-0000000009b2/theirs.jpg');

select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000009a1","role":"authenticated"}', true);
set local role authenticated;
do $$
begin
  if (select array_agg(name) from storage.objects where bucket_id = 'avatars')
     is distinct from array['00000000-0000-0000-0000-0000000009b1/mine.jpg'] then
    raise exception 'FAIL a member should list only their own pictures';
  end if;
  raise notice 'PASS a member lists only their own pictures';

  update public.users
  set avatar_path = '00000000-0000-0000-0000-0000000009b1/11111111-1111-4111-8111-111111111111.jpg'
  where id = '00000000-0000-0000-0000-0000000009b1';
  update public.users set avatar_path = null where id = '00000000-0000-0000-0000-0000000009b1';
  raise notice 'PASS a member sets their picture and takes it away';

  begin
    update public.users
    set avatar_path = '00000000-0000-0000-0000-0000000009b2/11111111-1111-4111-8111-111111111111.jpg'
    where id = '00000000-0000-0000-0000-0000000009b1';
    raise exception 'FAIL a member used another member''s picture';
  exception when check_violation then raise notice 'PASS a member can''t use another member''s picture';
  end;

  begin
    update public.users set avatar_path = 'https://example.com/picture.jpg' where id = '00000000-0000-0000-0000-0000000009b1';
    raise exception 'FAIL a picture pointed outside the bucket';
  exception when check_violation then raise notice 'PASS a picture can''t point outside the bucket';
  end;
end $$;
reset role;

set local role anon;
do $$
begin
  if exists (select 1 from storage.objects where bucket_id = 'avatars') then
    raise exception 'FAIL someone signed out listed the pictures';
  end if;
  raise notice 'PASS someone signed out lists nothing';
end $$;
reset role;

rollback;
