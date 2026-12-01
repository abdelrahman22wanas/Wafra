-- 0026_export_authorize_expiry.sql
-- Refines portal_export_authorize so a ready job past its retention window is
-- refused immediately, without waiting for the daily purge to flip it to
-- 'expired' (plan section 3.3.8: "refuses expired/failed jobs").
--
-- 0023 is already published, so this is a follow-up redefinition rather than
-- an edit.

create or replace function public.portal_export_authorize(
  p_job_id uuid,
  p_request_id uuid
)
returns table (storage_path text, checksum text)
language plpgsql
security definer
set search_path = public, pg_temp
volatile
as $$
declare
  v_job public.portal_export_jobs;
  v_audit bigint;
begin
  perform public.portal_require_permission('export.download');

  select * into v_job from public.portal_export_jobs where id = p_job_id;
  if v_job is null then
    raise exception 'export_job_not_found' using errcode = 'P0002';
  end if;

  if v_job.requested_by is distinct from auth.uid()
     and not public.portal_has_permission('export.audit') then
    raise exception 'export_download_forbidden' using errcode = '42501';
  end if;

  -- only a completed job with a file is downloadable.
  if v_job.status <> 'ready' or v_job.storage_path is null then
    raise exception 'export_not_downloadable' using errcode = '42501';
  end if;

  -- retention window: refuse as soon as it has passed, even if the purge has
  -- not run yet.
  if v_job.expires_at is not null and v_job.expires_at < now() then
    raise exception 'export_expired' using errcode = '42501';
  end if;

  if p_request_id is not null
     and public.portal_write_already_done(p_request_id, 'export.downloaded') then
    return query
    select v_job.storage_path, v_job.checksum;
  end if;

  update public.portal_export_jobs
     set downloaded_at = now(), download_count = download_count + 1
   where id = p_job_id;

  v_audit := public.portal_audit_write(
    'export.downloaded', 'export_job', p_job_id::text,
    jsonb_build_object('download_count', v_job.download_count),
    jsonb_build_object('download_count', v_job.download_count + 1),
    p_request_id, null
  );

  return query
  select v_job.storage_path, v_job.checksum;
end;
$$;

revoke all on function public.portal_export_authorize(uuid, uuid) from public;
revoke all on function public.portal_export_authorize(uuid, uuid) from anon;
revoke all on function public.portal_export_authorize(uuid, uuid) from service_role;
revoke execute on function public.portal_export_authorize(uuid, uuid) from authenticated;
grant execute on function public.portal_export_authorize(uuid, uuid) to authenticated;
