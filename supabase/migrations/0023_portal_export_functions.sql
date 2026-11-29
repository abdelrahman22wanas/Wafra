-- 0023_portal_export_functions.sql
-- Phase D: export subsystem database functions.
--
-- request / list / cancel / authorize / audit_export. The actual file
-- production (worker), signed URL (download) and purge are Edge Functions;
-- this layer owns the queue, permissions, rate limiting and audit rows.
--
-- Every function is security definer, sets search_path = public, checks a
-- permission via portal_require_permission, and write functions call
-- portal_audit_write in the same transaction.

-- ============================================================================
-- Read the export retention days from portal_settings (default 7, min 7).
-- ============================================================================

create or replace function public.portal_export_retention_days()
returns int
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v int;
begin
  select value::int into v from public.portal_settings
   where key = 'export.retention_days';
  if v is null or v < 7 then
    return 7;
  end if;
  return v;
end;
$$;

revoke all on function public.portal_export_retention_days() from public;
revoke all on function public.portal_export_retention_days() from anon;
revoke all on function public.portal_export_retention_days() from service_role;
grant execute on function public.portal_export_retention_days() to service_role;

-- ============================================================================
-- portal_export_request
-- ============================================================================

create or replace function public.portal_export_request(
  p_kind text,
  p_filters jsonb,
  p_request_id uuid
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
volatile
as $$
declare
  v_role public.portal_role;
  v_name text;
  v_job uuid;
  v_recent int;
  v_running int;
  v_audit bigint;
begin
  if p_kind not in ('directory_csv','catalogue_quality_csv','curation_bundle_json',
                    'dashboard_csv','audit_csv') then
    raise exception 'invalid_export_kind' using errcode = '22023';
  end if;

  select role, display_name into v_role, v_name from public.portal_users
   where id = auth.uid();

  -- audit exports need both audit.read and export.audit (admin/owner only).
  if p_kind = 'audit_csv' then
    perform public.portal_require_permission('audit.read');
    perform public.portal_require_permission('export.audit');
  else
    perform public.portal_require_permission('export.request');
  end if;

  if v_role is null then
    raise exception 'not_a_portal_user' using errcode = '42501';
  end if;

  -- rate limit: at most 5 jobs per user in the trailing 24 h.
  select count(*) into v_recent from public.portal_export_jobs
   where requested_by = auth.uid() and created_at > now() - interval '24 hours';
  if v_recent >= 5 then
    raise exception 'export_rate_limited' using errcode = '42501';
  end if;

  -- one running job per user.
  select count(*) into v_running from public.portal_export_jobs
   where requested_by = auth.uid() and status in ('queued','running');
  if v_running >= 1 then
    raise exception 'export_already_running' using errcode = '42501';
  end if;

  -- idempotency: if this request already created a job, return it.
  if p_request_id is not null then
    select entity_id::uuid into v_job from public.portal_audit_log
     where request_id = p_request_id and action = 'export.requested'
     limit 1;
    if found then
      return v_job;
    end if;
  end if;

  insert into public.portal_export_jobs
    (kind, status, requested_by, requested_by_role, requested_by_name,
     filters, expires_at)
  values
    (p_kind, 'queued', auth.uid(), v_role, v_name,
     coalesce(p_filters, '{}'::jsonb),
     now() + (public.portal_export_retention_days() || ' days')::interval)
  returning id into v_job;

  v_audit := public.portal_audit_write(
    'export.requested', 'export_job', v_job::text,
    null,
    jsonb_build_object('kind', p_kind, 'filters', coalesce(p_filters, '{}'::jsonb)),
    p_request_id, null
  );

  return v_job;
end;
$$;

revoke all on function public.portal_export_request(text, jsonb, uuid) from public;
revoke all on function public.portal_export_request(text, jsonb, uuid) from anon;
revoke all on function public.portal_export_request(text, jsonb, uuid) from service_role;
revoke execute on function public.portal_export_request(text, jsonb, uuid) from authenticated;
grant execute on function public.portal_export_request(text, jsonb, uuid) to authenticated;

-- ============================================================================
-- portal_export_list
-- ============================================================================

create or replace function public.portal_export_list(
  p_limit int default 20,
  p_offset int default 0
)
returns table (
  job_id uuid, kind text, status text, requested_by_name text,
  row_count int, created_at timestamptz, completed_at timestamptz,
  expires_at timestamptz, error_code text
)
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select
    j.id, j.kind, j.status, j.requested_by_name,
    j.row_count, j.created_at, j.completed_at, j.expires_at, j.error_code
  from public.portal_export_jobs j
  where (j.requested_by = auth.uid()
         or public.portal_has_permission('export.audit'))
  order by j.created_at desc
  limit least(coalesce(p_limit, 20), 200)
  offset coalesce(p_offset, 0);
$$;

revoke all on function public.portal_export_list(int, int) from public;
revoke all on function public.portal_export_list(int, int) from anon;
revoke all on function public.portal_export_list(int, int) from service_role;
revoke execute on function public.portal_export_list(int, int) from authenticated;
grant execute on function public.portal_export_list(int, int) to authenticated;

-- ============================================================================
-- portal_export_cancel
-- ============================================================================

create or replace function public.portal_export_cancel(
  p_job_id uuid,
  p_request_id uuid
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
volatile
as $$
declare
  v_job public.portal_export_jobs;
  v_audit bigint;
begin
  perform public.portal_require_permission('export.request');

  select * into v_job from public.portal_export_jobs where id = p_job_id;
  if v_job is null then
    raise exception 'export_job_not_found' using errcode = 'P0002';
  end if;

  -- ownership or an admin/owner (export.audit holder).
  if v_job.requested_by is distinct from auth.uid()
     and not public.portal_has_permission('export.audit') then
    raise exception 'export_cancel_forbidden' using errcode = '42501';
  end if;

  -- a ready or downloaded job cannot be cancelled.
  if v_job.status in ('ready', 'expired') then
    raise exception 'export_cannot_cancel' using errcode = '42501';
  end if;

  if p_request_id is not null
     and public.portal_write_already_done(p_request_id, 'export.cancelled') then
    return;
  end if;

  update public.portal_export_jobs set status = 'cancelled' where id = p_job_id;

  v_audit := public.portal_audit_write(
    'export.cancelled', 'export_job', p_job_id::text,
    jsonb_build_object('status', v_job.status),
    jsonb_build_object('status', 'cancelled'),
    p_request_id, null
  );
end;
$$;

revoke all on function public.portal_export_cancel(uuid, uuid) from public;
revoke all on function public.portal_export_cancel(uuid, uuid) from anon;
revoke all on function public.portal_export_cancel(uuid, uuid) from service_role;
revoke execute on function public.portal_export_cancel(uuid, uuid) from authenticated;
grant execute on function public.portal_export_cancel(uuid, uuid) to authenticated;

-- ============================================================================
-- portal_export_authorize
-- ============================================================================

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

  if v_job.status not in ('ready') then
    raise exception 'export_not_downloadable' using errcode = '42501';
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

-- ============================================================================
-- portal_audit_export
-- ============================================================================

create or replace function public.portal_audit_export(
  p_filters jsonb,
  p_request_id uuid
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
volatile
as $$
declare
  v_job uuid;
begin
  v_job := public.portal_export_request('audit_csv', p_filters, p_request_id);
  return v_job;
end;
$$;

revoke all on function public.portal_audit_export(jsonb, uuid) from public;
revoke all on function public.portal_audit_export(jsonb, uuid) from anon;
revoke all on function public.portal_audit_export(jsonb, uuid) from service_role;
revoke execute on function public.portal_audit_export(jsonb, uuid) from authenticated;
grant execute on function public.portal_audit_export(jsonb, uuid) to authenticated;
