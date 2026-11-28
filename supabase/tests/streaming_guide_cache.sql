begin;

insert into public.streaming_charts (region, charts) values ('us', '[{"service":"netflix"}]');
insert into public.show_watch_links (region, show_id, links) values ('us', 95396, '[{"service":"apple"}]');

set local role anon;
do $$
begin
  begin
    perform 1 from public.streaming_charts;
    raise exception 'FAIL anon read the charts cache';
  exception when insufficient_privilege then raise notice 'PASS anon cannot read the charts cache';
  end;
  begin
    perform 1 from public.show_watch_links;
    raise exception 'FAIL anon read the watch links cache';
  exception when insufficient_privilege then raise notice 'PASS anon cannot read the watch links cache';
  end;
end $$;
reset role;

select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000e1","role":"authenticated"}', true);
set local role authenticated;
do $$
begin
  begin
    update public.streaming_charts set charts = '[]';
    raise exception 'FAIL a member rewrote the charts cache';
  exception when insufficient_privilege then raise notice 'PASS members cannot write the charts cache';
  end;
  begin
    insert into public.show_watch_links (region, show_id, links) values ('us', 1, '[{"link":"https://example.com"}]');
    raise exception 'FAIL a member planted a watch link';
  exception when insufficient_privilege then raise notice 'PASS members cannot plant watch links';
  end;
end $$;
reset role;

do $$
begin
  begin
    insert into public.streaming_charts (region) values ('USA');
    raise exception 'FAIL a region that is not two lowercase letters was kept';
  exception when check_violation then raise notice 'PASS regions are two lowercase letters';
  end;
end $$;

rollback;
