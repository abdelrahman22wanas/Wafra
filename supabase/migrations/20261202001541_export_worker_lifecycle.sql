-- Permit the trusted export service to evaluate dashboard aggregates and to
-- record worker-owned export lifecycle transitions without table DML in clients.
grant execute on function public.portal_dashboard_summary(date,date) to service_role;
grant execute on function public.portal_dashboard_timeseries(text,date,date,text) to service_role;
grant select on public.curation_releases to service_role;
grant select on public.catalogue_issues to service_role;

drop function if exists public.portal_export_worker_finish(uuid,text,integer,text,text,text);
create function public.portal_export_worker_finish(
  p_job_id uuid,
  p_status text,
  p_row_count integer default null,
  p_storage_path text default null,
  p_checksum text default null,
  p_error_code text default null
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
volatile
as $$
declare
  v_job public.portal_export_jobs;
  v_action text;
begin
  if auth.role() <> 'service_role' then
    raise exception 'service_role_required' using errcode='42501';
  end if;
  select * into v_job from public.portal_export_jobs where id=p_job_id for update;
  if not found then raise exception 'export_job_not_found' using errcode='P0002'; end if;
  if p_status not in ('ready','failed','expired') then
    raise exception 'invalid_export_worker_status' using errcode='22023';
  end if;
  if p_status='ready' and (v_job.status <> 'running' or p_storage_path is null or p_checksum is null) then
    raise exception 'export_job_not_running' using errcode='42501';
  end if;
  if p_status='failed' and v_job.status <> 'running' then
    raise exception 'export_job_not_running' using errcode='42501';
  end if;
  if p_status='expired' and (v_job.status <> 'ready' or v_job.expires_at is null or v_job.expires_at > now()) then
    raise exception 'export_job_not_expired' using errcode='42501';
  end if;
  update public.portal_export_jobs set
    status=p_status,
    row_count=case when p_status='ready' then p_row_count else row_count end,
    storage_path=case when p_status='ready' then p_storage_path else storage_path end,
    checksum=case when p_status='ready' then p_checksum else checksum end,
    error_code=case when p_status='failed' then coalesce(p_error_code,'worker_failed') else null end,
    completed_at=case when p_status in ('ready','failed') then now() else completed_at end
  where id=p_job_id;
  v_action := case p_status when 'ready' then 'export.ready' when 'failed' then 'export.failed' else 'export.expired' end;
  perform public.portal_audit_write(v_action,'export_job',p_job_id::text,
    jsonb_build_object('status',v_job.status),
    jsonb_build_object('status',p_status,'row_count',case when p_status='ready' then p_row_count else null end,
      'error_code',case when p_status='failed' then coalesce(p_error_code,'worker_failed') else null end),
    null,null,case when p_status='failed' then 'failure' else 'success' end);
end;
$$;

revoke all on function public.portal_export_worker_finish(uuid,text,integer,text,text,text) from public,anon,authenticated;
grant execute on function public.portal_export_worker_finish(uuid,text,integer,text,text,text) to service_role;
