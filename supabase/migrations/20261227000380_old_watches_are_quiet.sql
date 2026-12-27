-- Marking episodes as watched some time ago, with no date, says where someone is with a show; nobody is told they finished it now.
create or replace trigger trg_notify_on_show_finished
  after insert or update on public.episode_watched
  for each row when (not coalesce(new.watched_at_unknown, false))
  execute function public.notify_on_show_finished();
