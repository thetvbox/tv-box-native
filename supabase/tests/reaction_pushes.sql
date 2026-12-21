begin;

-- Ann reacts to Ben's rating, season rating, finish and follow; the words come from Ben's rows, and opt-outs and repeats stop it.
select set_config('request.jwt.claims', '{}', true);

insert into public.users (id, email, username) values
  ('00000000-0000-0000-0000-000000000eb1', 'ann@pushes.dev', 'ann'),
  ('00000000-0000-0000-0000-000000000eb2', 'ben@pushes.dev', 'ben'),
  ('00000000-0000-0000-0000-000000000eb3', 'cal@pushes.dev', 'cal');
insert into public.show_ratings (user_id, show_id, show_name, rating) values
  ('00000000-0000-0000-0000-000000000eb2', 1, 'Andor', 5);
insert into public.season_ratings (user_id, show_id, show_name, season_number, rating) values
  ('00000000-0000-0000-0000-000000000eb2', 1, 'Andor', 2, 4.5);
insert into public.episode_watched (user_id, show_id, show_name, season_number, episode_number) values
  ('00000000-0000-0000-0000-000000000eb2', 2, 'The Bear', 1, 1);
insert into public.activity_reactions (id, event_user_id, event_key, user_id, emoji) values
  ('00000000-0000-0000-0000-000000000ec1', '00000000-0000-0000-0000-000000000eb2', 'show-1', '00000000-0000-0000-0000-000000000eb1', '🔥'),
  ('00000000-0000-0000-0000-000000000ec2', '00000000-0000-0000-0000-000000000eb2', 'show-1-season-2', '00000000-0000-0000-0000-000000000eb1', '❤️'),
  ('00000000-0000-0000-0000-000000000ec3', '00000000-0000-0000-0000-000000000eb2', 'show-2', '00000000-0000-0000-0000-000000000eb1', '👏'),
  ('00000000-0000-0000-0000-000000000ec4', '00000000-0000-0000-0000-000000000eb2',
    'follow-00000000-0000-0000-0000-000000000eb3', '00000000-0000-0000-0000-000000000eb1', '😮'),
  ('00000000-0000-0000-0000-000000000ec5', '00000000-0000-0000-0000-000000000eb2', 'show-2', '00000000-0000-0000-0000-000000000eb2', '😂');

create or replace function pg_temp.words(reaction uuid) returns text language sql as $$
  select coalesce((select reactor || ' ' || emoji || ' ' || about from public.reaction_push(reaction)), 'none')
$$;

create or replace function pg_temp.expect(label text, actual text, expected text) returns void language plpgsql as $$
begin
  if actual is distinct from expected then raise exception 'FAIL %: got %, expected %', label, actual, expected; end if;
  raise notice 'PASS %', label;
end $$;

select pg_temp.expect('a rating is named from the member''s own row',
  pg_temp.words('00000000-0000-0000-0000-000000000ec1'), 'ann 🔥 your rating of Andor');
select pg_temp.expect('a season rating names the season',
  pg_temp.words('00000000-0000-0000-0000-000000000ec2'), 'ann ❤️ your rating of Season 2 of Andor');
select pg_temp.expect('a finish without a rating says so',
  pg_temp.words('00000000-0000-0000-0000-000000000ec3'), 'ann 👏 you finishing The Bear');
select pg_temp.expect('a follow names who was followed',
  pg_temp.words('00000000-0000-0000-0000-000000000ec4'), 'ann 😮 you following @cal');
select pg_temp.expect('no push for reacting to yourself', pg_temp.words('00000000-0000-0000-0000-000000000ec5'), 'none');

insert into public.reaction_pushes (reactor_id, event_user_id, event_key) values
  ('00000000-0000-0000-0000-000000000eb1', '00000000-0000-0000-0000-000000000eb2', 'show-1');
select pg_temp.expect('a friend is told about an entry only once', pg_temp.words('00000000-0000-0000-0000-000000000ec1'), 'none');

insert into public.reaction_push_opt_outs (user_id) values ('00000000-0000-0000-0000-000000000eb2');
select pg_temp.expect('nothing goes to a member who turned it off', pg_temp.words('00000000-0000-0000-0000-000000000ec2'), 'none');

do $$
begin
  if not exists (select 1 from pg_trigger where tgname = 'request_reaction_push' and not tgisinternal) then
    raise exception 'FAIL new reactions are not handed to the push';
  end if;
  perform set_config('request.jwt.claims', '{"role":"authenticated"}', true);
  set local role authenticated;
  begin
    perform * from public.reaction_push('00000000-0000-0000-0000-000000000ec1');
    raise exception 'FAIL a member read the push words';
  exception when insufficient_privilege then null;
  end;
  begin
    perform * from public.reaction_pushes;
    raise exception 'FAIL a member read who was told';
  exception when insufficient_privilege then null;
  end;
  reset role;
  raise notice 'PASS only the function reads reaction pushes, and each new reaction is handed over';
end $$;

rollback;
