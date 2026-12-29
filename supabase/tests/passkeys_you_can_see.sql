begin;
\ir support/helpers.sql

insert into auth.users (id, aud, role, email, email_confirmed_at) values
  ('00000000-0000-0000-0000-000000000ca1', 'authenticated', 'authenticated', 'Ida@Test.dev', now()),
  ('00000000-0000-0000-0000-000000000ca2', 'authenticated', 'authenticated', 'relay@test.dev', now()),
  ('00000000-0000-0000-0000-000000000ca3', 'authenticated', 'authenticated', 'jon@test.dev', now());
insert into auth.identities (provider_id, user_id, identity_data, provider) values
  ('ca1', '00000000-0000-0000-0000-000000000ca1', '{}', 'email'),
  ('ca2', '00000000-0000-0000-0000-000000000ca2', '{}', 'apple'),
  ('ca3', '00000000-0000-0000-0000-000000000ca3', '{}', 'email');
insert into public.users (id, email, username, auth_user_id) values
  ('00000000-0000-0000-0000-000000000cb1', 'ida@test.dev', 'ida', '00000000-0000-0000-0000-000000000ca1'),
  ('00000000-0000-0000-0000-000000000cb3', 'jon@test.dev', 'jon', '00000000-0000-0000-0000-000000000ca3');
insert into public.user_auth_links (auth_user_id, user_id, provider) values
  ('00000000-0000-0000-0000-000000000ca1', '00000000-0000-0000-0000-000000000cb1', 'email'),
  ('00000000-0000-0000-0000-000000000ca2', '00000000-0000-0000-0000-000000000cb1', 'apple');
insert into public.webauthn_credentials (id, user_id, credential_id, public_key, aaguid, backed_up) values
  ('00000000-0000-0000-0000-000000000cc1', '00000000-0000-0000-0000-000000000cb1', 'one', 'key', 'fbfc3007-154e-4ecc-8c0b-6e020557d7bd', true),
  ('00000000-0000-0000-0000-000000000cc2', '00000000-0000-0000-0000-000000000cb1', 'two', 'key', null, false),
  ('00000000-0000-0000-0000-000000000cc3', '00000000-0000-0000-0000-000000000cb3', 'three', 'key', null, false);

select pg_temp.expect('a member sees their own passkeys', pg_temp.count_as('00000000-0000-0000-0000-000000000ca1',
  $q$select count(*) from public.my_passkeys() where credential_id in ('one', 'two')$q$), 2);
select pg_temp.expect('from any of their logins', pg_temp.count_as('00000000-0000-0000-0000-000000000ca2',
  'select count(*) from public.my_passkeys()'), 2);
select pg_temp.expect('and nobody else''s', pg_temp.count_as('00000000-0000-0000-0000-000000000ca3',
  'select count(*) from public.my_passkeys()'), 1);
select pg_temp.expect('nobody signed out can ask', pg_temp.count_as(null, 'select count(*) from public.my_passkeys()'), -1);
select pg_temp.expect('nor ask for logins', pg_temp.count_as(null, 'select count(*) from public.my_logins()'), -1);
select pg_temp.expect('nor take a passkey away',
  pg_temp.rows_as(null, $q$select public.remove_passkey('00000000-0000-0000-0000-000000000cc1')$q$), -1);
select pg_temp.expect('the keys themselves stay the server''s', pg_temp.count_as('00000000-0000-0000-0000-000000000ca1',
  'select count(public_key) from public.webauthn_credentials'), -1);

select pg_temp.expect('Apple and email are both listed', pg_temp.count_as('00000000-0000-0000-0000-000000000ca1',
  $q$select count(*) from public.my_logins() where (provider, email) in (('apple', 'relay@test.dev'), ('email', 'ida@test.dev'))$q$), 2);
select pg_temp.expect('and only the member''s own', pg_temp.count_as('00000000-0000-0000-0000-000000000ca3',
  'select count(*) from public.my_logins()'), 1);

select pg_temp.rows_as('00000000-0000-0000-0000-000000000ca3', $q$select public.remove_passkey('00000000-0000-0000-0000-000000000cc1')$q$);
select pg_temp.expect('nobody takes away someone else''s passkey',
  (select count(*)::int from public.webauthn_credentials where credential_id = 'one'), 1);
select pg_temp.rows_as('00000000-0000-0000-0000-000000000ca1', $q$select public.remove_passkey('00000000-0000-0000-0000-000000000cc1')$q$);
select pg_temp.expect('a member takes away their own',
  (select count(*)::int from public.webauthn_credentials where credential_id = 'one'), 0);

rollback;
