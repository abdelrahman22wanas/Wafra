-- 0025_export_storage_retention.sql
-- Phase F: export storage bucket + retention purge.
--
-- The private 'portal-exports' bucket holds generated export files. The plan
-- (section 3.2.5) is explicit: there is no public bucket and no direct Storage
-- policy for portal users. Files are written by the service-role worker and
-- read only through a short-lived signed URL created by the download Edge
-- Function, so the bucket is private and no permissive policy is added.
--
-- portal_export_purge_expired is the DB-side half of the retention job: it
-- flips overdue jobs to 'expired', audits 'export.expired' per job and returns
-- the object paths so the purge Edge Function can delete the files. It is
-- service-role only.

-- ============================================================================
-- Private export bucket
-- ============================================================================

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'portal-exports',
  'portal-exports',
  false,
  104857600, -- 100 MiB
  array['text/csv', 'application/json', 'text/plain']
)
on conflict (id) do update
  set public             = false,
      file_size_limit    = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- Note: no Storage policy is created for this bucket. portal users therefore
-- have no direct object access (deny-by-default), which is the intended state.

-- ============================================================================
-- portal_export_purge_expired
--   * marks overdue terminal jobs 'expired'
--   * audits export.expired with a null actor (system action)
--   * returns (job_id, object_path) for the Edge Function to delete
-- ============================================================================

create or replace function public.portal_export_purge_expired(
  p_limit int default 100
)
returns table (job_id uuid, object_path text)
language plpgsql
security definer
set search_path = public, pg_temp
volatile
as $$
declare
  v_job public.portal_export_jobs;
begin
  for v_job in
    select *
      from public.portal_export_jobs
     where status in ('ready', 'failed', 'cancelled')
       and expires_at is not null
       and expires_at < now()
     order by expires_at
     limit least(coalesce(p_limit, 100), 500)
       for update skip locked
  loop
    update public.portal_export_jobs
       set status = 'expired'
     where id = v_job.id;

    perform public.portal_audit_write(
      'export.expired',
      'export_job',
      v_job.id::text,
      jsonb_build_object('status', v_job.status,
                         'expires_at', v_job.expires_at),
      jsonb_build_object('status', 'expired'),
      null,
      'retention purge'
    );

    job_id := v_job.id;
    object_path := v_job.storage_path;
    return next;
  end loop;
end;
$$;

revoke all on function public.portal_export_purge_expired(int) from public;
revoke all on function public.portal_export_purge_expired(int) from anon;
revoke all on function public.portal_export_purge_expired(int) from authenticated;
revoke all on function public.portal_export_purge_expired(int) from service_role;
grant execute on function public.portal_export_purge_expired(int) to service_role;
