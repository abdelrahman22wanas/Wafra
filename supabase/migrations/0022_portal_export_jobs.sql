-- 0022_portal_export_jobs.sql
-- Phase D (export subsystem, database side).
--
-- Adds the controlled export queue/history table. Export files are produced by
-- the portal-export-worker Edge Function into the private 'portal-exports'
-- Storage bucket; this migration only adds the Postgres-side queue that the
-- request/list/cancel/authorize functions (0023) and the worker operate on.
--
-- Deny-by-default: no direct DML for anon/authenticated; every access goes
-- through the security-definer functions in 0023.

-- ============================================================================
-- portal_export_jobs
-- ============================================================================

create table public.portal_export_jobs (
  id                 uuid primary key default gen_random_uuid(),
  kind               text not null check (kind in
                       ('directory_csv', 'catalogue_quality_csv',
                        'curation_bundle_json', 'dashboard_csv', 'audit_csv')),
  status             text not null default 'queued'
                     check (status in ('queued', 'running', 'ready',
                                       'failed', 'expired', 'cancelled')),
  requested_by       uuid references auth.users(id) on delete set null,
  requested_by_role  public.portal_role,
  requested_by_name  text,
  filters            jsonb not null default '{}'::jsonb,
  row_count          integer,
  storage_path       text,
  checksum           text,
  error_code         text,
  created_at         timestamptz not null default now(),
  started_at         timestamptz,
  completed_at       timestamptz,
  expires_at         timestamptz,
  downloaded_at      timestamptz,
  download_count     integer not null default 0
);

create index portal_export_jobs_requester_idx
  on public.portal_export_jobs (requested_by, created_at desc);
create index portal_export_jobs_status_idx
  on public.portal_export_jobs (status, created_at);

alter table public.portal_export_jobs enable row level security;
-- deny-by-default; access only through the security-definer functions.
revoke all on public.portal_export_jobs from public;
revoke all on public.portal_export_jobs from anon;
revoke all on public.portal_export_jobs from authenticated;
revoke all on public.portal_export_jobs from service_role;

-- The worker (service role) must be able to read and update jobs it processes.
grant select on public.portal_export_jobs to service_role;
grant update on public.portal_export_jobs to service_role;
grant insert on public.portal_export_jobs to service_role;
