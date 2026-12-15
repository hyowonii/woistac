-- Nightly recompute (issue #12): recency weights decay with time, so a
-- place's status can change even when nobody reports. Uses pg_cron, which
-- Supabase offers; skipped where the extension is not available.

do $$
begin
  if exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    create extension if not exists pg_cron;
    perform cron.schedule(
      'refresh-ac-status-nightly',
      '15 2 * * *', -- 02:15 UTC every day
      'select public.refresh_all_ac_status()'
    );
  else
    raise notice 'pg_cron not available: schedule refresh_all_ac_status() elsewhere';
  end if;
end;
$$;
