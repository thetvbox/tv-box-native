begin;

-- Ann follows Ben and Cal; Ben watched three Andor and one Bear this week, Cal only an old episode and an undated import.
select set_config('request.jwt.claims', '{}', true);

insert into auth.users (id, aud, role, email, email_confirmed_at) values
  ('00000000-0000-0000-0000-000000000da1', 'authenticated', 'authenticated', 'ann@digest.dev', now()),
  ('00000000-0000-0000-0000-000000000da2', 'authenticated', 'authenticated', 'ben@digest.dev', now());
insert into public.users (id, email, username) values
  ('00000000-0000-0000-0000-000000000db1', 'ann@digest.dev', 'ann'),
  ('00000000-0000-0000-0000-000000000db2', 'ben@digest.dev', 'ben'),
  ('00000000-0000-0000-0000-000000000db3', 'cal@digest.dev', 'cal'),
  ('00000000-0000-0000-0000-000000000db4', 'dee@digest.dev', 'dee');
insert into public.user_auth_links (auth_user_id, user_id, provider) values
  ('00000000-0000-0000-0000-000000000da1', '00000000-0000-0000-0000-000000000db1', 'passkey'),
  ('00000000-0000-0000-0000-000000000da2', '00000000-0000-0000-0000-000000000db2', 'passkey');
insert into public.follows (follower_id, followed_id) values
  ('00000000-0000-0000-0000-000000000db1', '00000000-0000-0000-0000-000000000db2'),
  ('00000000-0000-0000-0000-000000000db1', '00000000-0000-0000-0000-000000000db3'),
  ('00000000-0000-0000-0000-000000000db4', '00000000-0000-0000-0000-000000000db2');
insert into public.apns_devices (token, user_id, environment) values
  (repeat('d', 64), '00000000-0000-0000-0000-000000000db1', 'sandbox');
insert into public.episode_watched (user_id, show_id, show_name, season_number, episode_number, watched_at, watched_at_unknown) values
  ('00000000-0000-0000-0000-000000000db2', 1, 'Andor', 1, 1, now() - interval '1 day', false),
  ('00000000-0000-0000-0000-000000000db2', 1, 'Andor', 1, 2, now() - interval '1 day', false),
  ('00000000-0000-0000-0000-000000000db2', 1, 'Andor', 1, 3, now() - interval '2 days', false),
  ('00000000-0000-0000-0000-000000000db2', 2, 'The Bear', 1, 1, now() - interval '3 days', false),
  ('00000000-0000-0000-0000-000000000db3', 3, 'Lost', 1, 1, now() - interval '30 days', false),
  ('00000000-0000-0000-0000-000000000db3', 3, 'Lost', 1, 2, now(), true);

create or replace function pg_temp.rows_as(auth_id text, statement text) returns int language plpgsql as $$
declare n int;
begin
  perform set_config('request.jwt.claims', '{"sub":"' || auth_id || '","role":"authenticated"}', true);
  set local role authenticated;
  begin
    execute statement;
    get diagnostics n = row_count;
  exception when insufficient_privilege then n := -1;
  end;
  reset role;
  return n;
end $$;

do $$
declare
  entries text;
begin
  select string_agg(friend_username || ':' || episodes || ':' || top_show, ',')
    into entries from public.weekly_digest_entries(now() - interval '7 days');
  if entries is distinct from 'ben:4:Andor' then
    raise exception 'FAIL the digest should hold only Ben''s week for Ann, got %', entries;
  end if;
  raise notice 'PASS the digest counts dated episodes this week, for members with an iPhone';
end $$;

do $$
declare
  others int := pg_temp.rows_as('00000000-0000-0000-0000-000000000da2',
    $q$insert into public.weekly_digest_opt_outs (user_id) values ('00000000-0000-0000-0000-000000000db1')$q$);
  mine int := pg_temp.rows_as('00000000-0000-0000-0000-000000000da1',
    $q$insert into public.weekly_digest_opt_outs (user_id) values ('00000000-0000-0000-0000-000000000db1')$q$);
begin
  if others <> -1 then raise exception 'FAIL a member turned the digest off for someone else'; end if;
  if mine <> 1 then raise exception 'FAIL a member could not turn their digest off'; end if;
  if exists (select 1 from public.weekly_digest_entries(now() - interval '7 days')) then
    raise exception 'FAIL the digest still goes to a member who turned it off';
  end if;
  if pg_temp.rows_as('00000000-0000-0000-0000-000000000da1', 'delete from public.weekly_digest_opt_outs') <> 1 then
    raise exception 'FAIL a member could not turn their digest back on';
  end if;
  raise notice 'PASS members turn only their own digest off and on';
end $$;

do $$
begin
  perform set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-000000000da1","role":"authenticated"}', true);
  set local role authenticated;
  begin
    perform * from public.weekly_digest_entries(now());
    raise exception 'FAIL a member read the digest entries';
  exception when insufficient_privilege then null;
  end;
  begin
    perform * from public.weekly_digests;
    raise exception 'FAIL a member read who was sent the digest';
  exception when insufficient_privilege then null;
  end;
  reset role;
  if not exists (select 1 from cron.job where jobname = 'weekly-digest' and schedule = '0 14 * * 0') then
    raise exception 'FAIL the weekly digest is not scheduled';
  end if;
  perform private.request_weekly_digest();
  raise notice 'PASS only the function reads the digest, and it is scheduled for Sundays';
end $$;

rollback;
