-- Index both members on a report, which deleting either account looks up, in place of the open-reports index.

drop index public.member_reports_open_idx;
create index member_reports_reporter_id_idx on public.member_reports (reporter_id);
create index member_reports_reported_id_idx on public.member_reports (reported_id);
