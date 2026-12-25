begin;

select set_config('request.jwt.claims', '{}', true);

-- Kim orders her list; Lee can't reorder it, and a show added afterwards still comes first.
insert into auth.users (id, aud, role, email, email_confirmed_at) values
  ('00000000-0000-0000-0000-0000000008a1', 'authenticated', 'authenticated', 'kim@test.dev', now()),
  ('00000000-0000-0000-0000-0000000008a2', 'authenticated', 'authenticated', 'lee@test.dev', now());
insert into public.users (id, email, username) values
  ('00000000-0000-0000-0000-0000000008b1', 'kim@test.dev', 'kim'),
  ('00000000-0000-0000-0000-0000000008b2', 'lee@test.dev', 'lee');
insert into public.user_auth_links (auth_user_id, user_id, provider) values
  ('00000000-0000-0000-0000-0000000008a1', '00000000-0000-0000-0000-0000000008b1', 'passkey'),
  ('00000000-0000-0000-0000-0000000008a2', '00000000-0000-0000-0000-0000000008b2', 'passkey');
insert into public.show_lists (id, user_id, name) values
  ('00000000-0000-0000-0000-0000000008c1', '00000000-0000-0000-0000-0000000008b1', 'Favorites');
insert into public.show_list_items (list_id, show_id, show_name, added_at) values
  ('00000000-0000-0000-0000-0000000008c1', 1, 'Severance', '2026-01-01T00:00:00Z'),
  ('00000000-0000-0000-0000-0000000008c1', 2, 'Andor', '2026-01-02T00:00:00Z'),
  ('00000000-0000-0000-0000-0000000008c1', 3, 'The Bear', '2026-01-03T00:00:00Z');

create or replace function pg_temp.reorder_as(auth_id text, show_ids integer[]) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims', '{"sub":"' || auth_id || '","role":"authenticated"}', true);
  set local role authenticated;
  perform public.reorder_list_items('00000000-0000-0000-0000-0000000008c1', show_ids);
  reset role;
end $$;

create or replace function pg_temp.order_now() returns integer[] language sql as $$
  select array_agg(show_id order by position asc nulls first, added_at desc)
  from public.show_list_items where list_id = '00000000-0000-0000-0000-0000000008c1';
$$;

do $$
begin
  perform pg_temp.reorder_as('00000000-0000-0000-0000-0000000008a1', array[1, 3, 2]);
  if pg_temp.order_now() <> array[1, 3, 2] then
    raise exception 'FAIL the owner''s order was not kept: %', pg_temp.order_now();
  end if;
  perform pg_temp.reorder_as('00000000-0000-0000-0000-0000000008a2', array[2, 3, 1]);
  if pg_temp.order_now() <> array[1, 3, 2] then
    raise exception 'FAIL another member reordered the list';
  end if;
  insert into public.show_list_items (list_id, show_id, show_name) values ('00000000-0000-0000-0000-0000000008c1', 4, 'Shogun');
  if pg_temp.order_now() <> array[4, 1, 3, 2] then
    raise exception 'FAIL a show added after ordering did not come first: %', pg_temp.order_now();
  end if;
  raise notice 'PASS owners order their lists, no one else can, and new shows come first';
end $$;

rollback;
