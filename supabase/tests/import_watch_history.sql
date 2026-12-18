begin;

-- Ada imports history: new episodes come in, ones she already logged keep their date, Bob's can't be written, and finishing
-- a show by import tells her followers nothing, while finishing one by hand still does.
insert into auth.users (id, aud, role, email, email_confirmed_at) values
  ('00000000-0000-0000-0000-0000000007a1', 'authenticated', 'authenticated', 'ivy@test.dev', now()),
  ('00000000-0000-0000-0000-0000000007a2', 'authenticated', 'authenticated', 'jon@test.dev', now());
insert into public.users (id, email, username, auth_user_id) values
  ('00000000-0000-0000-0000-0000000007b1', 'ivy@test.dev', 'ivy', '00000000-0000-0000-0000-0000000007a1'),
  ('00000000-0000-0000-0000-0000000007b2', 'jon@test.dev', 'jon', '00000000-0000-0000-0000-0000000007a2');
insert into public.follows (follower_id, followed_id) values
  ('00000000-0000-0000-0000-0000000007b2', '00000000-0000-0000-0000-0000000007b1');
insert into public.episode_watched (user_id, show_id, show_name, show_total_episodes, season_number, episode_number, watched_at) values
  ('00000000-0000-0000-0000-0000000007b1', 1, 'Severance', 2, 1, 1, '2024-01-01T00:00:00Z');

create or replace function pg_temp.import_as(auth_id text, rows jsonb) returns int language plpgsql as $$
declare n int;
begin
  perform set_config('request.jwt.claims', '{"sub":"' || auth_id || '","role":"authenticated"}', true);
  set local role authenticated;
  begin
    n := public.import_watched_episodes(rows);
  exception when insufficient_privilege then n := -1;
  end;
  reset role;
  return n;
end $$;

do $$
declare
  ivy constant text := '00000000-0000-0000-0000-0000000007a1';
  history jsonb := '[
    {"user_id":"00000000-0000-0000-0000-0000000007b1","show_id":1,"show_name":"Severance","show_total_episodes":2,
     "season_number":1,"episode_number":1,"watched_at":"2026-01-01T00:00:00Z"},
    {"user_id":"00000000-0000-0000-0000-0000000007b1","show_id":1,"show_name":"Severance","show_total_episodes":2,
     "season_number":1,"episode_number":2,"watched_at_unknown":true,"runtime_minutes":50}
  ]';
  added int;
begin
  added := pg_temp.import_as(ivy, history);
  if added <> 1 then
    raise exception 'FAIL an import added % episodes, expected only the one not already logged', added;
  end if;
  if (select watched_at from public.episode_watched where show_id = 1 and episode_number = 1) <> '2024-01-01T00:00:00Z' then
    raise exception 'FAIL an import changed the date of an episode already logged';
  end if;
  if not (select watched_at_unknown from public.episode_watched where show_id = 1 and episode_number = 2) then
    raise exception 'FAIL an episode imported without a date was given one';
  end if;
  if exists (select 1 from public.notifications where type = 'show_finished' and show_id = 1) then
    raise exception 'FAIL finishing a show by import told followers';
  end if;
  if pg_temp.import_as(ivy, '[{"user_id":"00000000-0000-0000-0000-0000000007b2","show_id":2,"show_name":"Andor",
      "season_number":1,"episode_number":1}]') <> -1 then
    raise exception 'FAIL an import wrote another member''s history';
  end if;
  insert into public.episode_watched (user_id, show_id, show_name, show_total_episodes, season_number, episode_number) values
    ('00000000-0000-0000-0000-0000000007b1', 3, 'The Bear', 1, 1, 1);
  if not exists (select 1 from public.notifications where type = 'show_finished' and show_id = 3) then
    raise exception 'FAIL finishing a show by hand no longer tells followers';
  end if;
  raise notice 'PASS imports add only new episodes, keep logged dates, stay in the member''s own history, and tell no one';
end $$;

rollback;
