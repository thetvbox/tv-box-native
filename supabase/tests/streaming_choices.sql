begin;
\ir support/helpers.sql

insert into auth.users (id, aud, role, email, email_confirmed_at) values
  ('00000000-0000-0000-0000-00000000fea1', 'authenticated', 'authenticated', 'ann@choice.dev', now()),
  ('00000000-0000-0000-0000-00000000fea2', 'authenticated', 'authenticated', 'ben@choice.dev', now());
insert into public.users (id, email, username, auth_user_id) values
  ('00000000-0000-0000-0000-00000000feb1', 'ann@choice.dev', 'ann_c', '00000000-0000-0000-0000-00000000fea1'),
  ('00000000-0000-0000-0000-00000000feb2', 'ben@choice.dev', 'ben_c', '00000000-0000-0000-0000-00000000fea2');

select pg_temp.expect('a member says where a show streams for them', pg_temp.rows_as('00000000-0000-0000-0000-00000000fea1',
  $q$insert into public.streaming_choices (show_id, provider_id, provider_name) values (1, 8, 'Netflix')$q$), 1);
select pg_temp.expect('and changes their mind', pg_temp.rows_as('00000000-0000-0000-0000-00000000fea1',
  $q$insert into public.streaming_choices (show_id, provider_id, provider_name) values (1, 9, 'Prime Video')
    on conflict (user_id, show_id) do update set provider_id = excluded.provider_id, provider_name = excluded.provider_name$q$), 1);
select pg_temp.expect('nobody else sees it', pg_temp.count_as('00000000-0000-0000-0000-00000000fea2', 'select count(*) from public.streaming_choices'), 0);
select pg_temp.expect('or changes it', pg_temp.rows_as('00000000-0000-0000-0000-00000000fea2', 'delete from public.streaming_choices'), 0);
select pg_temp.expect('or sets it for them', pg_temp.rows_as('00000000-0000-0000-0000-00000000fea2',
  $q$insert into public.streaming_choices (user_id, show_id, provider_id, provider_name)
    values ('00000000-0000-0000-0000-00000000feb1', 2, 8, 'Netflix')$q$), -1);
select pg_temp.expect('the shared answer is no longer anyone''s to change', pg_temp.rows_as('00000000-0000-0000-0000-00000000fea1',
  $q$insert into public.show_streaming_overrides (show_id, provider_id, provider_name) values (77, 8, 'Netflix')$q$), -1);

rollback;
