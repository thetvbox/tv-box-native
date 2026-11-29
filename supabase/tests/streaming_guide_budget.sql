begin;

-- The allowance is all or nothing: a spend that would pass the limit counts nothing.
do $$
begin
  delete from public.streaming_api_usage;
  if not public.spend_streaming_calls('charts', 7, 10) then raise exception 'FAIL a spend within the allowance was refused'; end if;
  if public.spend_streaming_calls('charts', 7, 10) then raise exception 'FAIL a spend past the allowance went through'; end if;
  if (select calls from public.streaming_api_usage where kind = 'charts') <> 7 then
    raise exception 'FAIL a refused spend was still counted';
  end if;
  if not public.spend_streaming_calls('links', 1, 10) then raise exception 'FAIL each kind has its own allowance'; end if;
  raise notice 'PASS the monthly allowance holds per kind, all or nothing';
end $$;

-- One request claims a stale region's refresh; others are turned away until it lapses or the charts are fresh.
do $$
begin
  if not public.claim_streaming_charts('zq', now(), interval '5 minutes') then raise exception 'FAIL a stale region was not claimed'; end if;
  if public.claim_streaming_charts('zq', now(), interval '5 minutes') then raise exception 'FAIL a claimed region was claimed twice'; end if;
  update public.streaming_charts set claimed_until = null, fetched_at = now() where region = 'zq';
  if public.claim_streaming_charts('zq', now() - interval '12 hours', interval '5 minutes') then
    raise exception 'FAIL fresh charts were claimed for a refresh';
  end if;
  raise notice 'PASS one request at a time refreshes a stale region';
end $$;

set local role authenticated;
do $$
begin
  begin
    perform public.spend_streaming_calls('links', 1, 1000);
    raise exception 'FAIL a member spent the API allowance';
  exception when insufficient_privilege then raise notice 'PASS members cannot spend the API allowance';
  end;
  begin
    perform public.claim_streaming_charts('us', now(), interval '5 minutes');
    raise exception 'FAIL a member claimed a charts refresh';
  exception when insufficient_privilege then raise notice 'PASS members cannot claim a charts refresh';
  end;
  begin
    perform 1 from public.streaming_api_usage;
    raise exception 'FAIL a member read the API usage';
  exception when insufficient_privilege then raise notice 'PASS members cannot read the API usage';
  end;
end $$;
reset role;

rollback;
