-- Runs SQL as a member, or as nobody when the login is null, with -1 for what the rules refuse; and checks an answer.

create or replace function pg_temp.rows_as(auth_id text, statement text) returns int language plpgsql as $$
declare n int;
begin
  perform set_config('request.jwt.claims', coalesce('{"sub":"' || auth_id || '","role":"authenticated"}', '{}'), true);
  execute format('set local role %s', case when auth_id is null then 'anon' else 'authenticated' end);
  begin
    execute statement;
    get diagnostics n = row_count;
  exception when insufficient_privilege or check_violation then n := -1;
  end;
  reset role;
  return n;
end $$;

create or replace function pg_temp.count_as(auth_id text, query text) returns int language plpgsql as $$
declare n int;
begin
  perform set_config('request.jwt.claims', coalesce('{"sub":"' || auth_id || '","role":"authenticated"}', '{}'), true);
  execute format('set local role %s', case when auth_id is null then 'anon' else 'authenticated' end);
  begin
    execute query into n;
  exception when insufficient_privilege then n := -1;
  end;
  reset role;
  return n;
end $$;

create or replace function pg_temp.expect(label text, actual anyelement, expected anyelement) returns void language plpgsql as $$
begin
  if actual is distinct from expected then raise exception 'FAIL %: got %, expected %', label, actual, expected; end if;
  raise notice 'PASS %', label;
end $$;

