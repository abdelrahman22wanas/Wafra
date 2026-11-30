-- Phase F: pgTAP tests for the export bucket + retention purge (0025).
--
-- Covers: the private 'portal-exports' bucket exists with no portal-user
-- Storage policy, the purge flips overdue terminal jobs to 'expired' and
-- returns their object paths, it leaves current/queued jobs alone, it audits
-- export.expired, and authenticated cannot execute it.
--
-- The test owns its fixture rows and resets them before each assertion, so it
-- is idempotent across `supabase test db` runs (the audit log is append-only,
-- so its assertion is a >= check on a fixed job id).

\set ON_ERROR_STOP on

select plan(8);

-- ============================================================================
-- Helpers
-- ============================================================================

-- Upsert three deterministic jobs:
--   f1: ready, overdue      -> must expire
--   f2: ready, in the future -> must stay ready
--   f3: queued, overdue      -> must stay queued (worker owns it)
create or replace function pg_temp.pf_reset()
returns void
language plpgsql as $$
begin
  reset role;
  insert into public.portal_export_jobs
    (id, kind, status, filters, storage_path, checksum,
     created_at, completed_at, expires_at)
  values
    ('f0000000-0000-4000-8000-f00000000001', 'directory_csv', 'ready',
     '{}'::jsonb, 'portal-exports/f1.csv', 'ck1',
     now() - interval '10 days', now() - interval '10 days', now() - interval '1 day'),
    ('f0000000-0000-4000-8000-f00000000002', 'directory_csv', 'ready',
     '{}'::jsonb, 'portal-exports/f2.csv', 'ck2',
     now(), now(), now() + interval '6 days'),
    ('f0000000-0000-4000-8000-f00000000003', 'directory_csv', 'queued',
     '{}'::jsonb, null, null,
     now(), null, now() - interval '1 day')
  on conflict (id) do update
    set status       = excluded.status,
        storage_path = excluded.storage_path,
        checksum     = excluded.checksum,
        created_at   = excluded.created_at,
        completed_at = excluded.completed_at,
        expires_at   = excluded.expires_at;
end $$;

create or replace function pg_temp.pf_purge()
returns void
language plpgsql as $$
begin
  reset role;
  perform public.portal_export_purge_expired(50);
end $$;

create or replace function pg_temp.pf_status(p_id uuid)
returns text
language plpgsql as $$
declare v text;
begin
  reset role;
  select status into v from public.portal_export_jobs where id = p_id;
  return v;
end $$;

create or replace function pg_temp.pf_returned_path(p_id uuid)
returns text
language plpgsql as $$
declare v text;
begin
  reset role;
  select object_path into v
    from public.portal_export_purge_expired(50)
   where job_id = p_id;
  return coalesce(v, '');
end $$;

create or replace function pg_temp.pf_audit_count(p_id uuid)
returns bigint
language plpgsql as $$
declare v bigint;
begin
  reset role;
  select count(*) into v
    from public.portal_audit_log
   where action = 'export.expired'
     and entity_type = 'export_job'
     and entity_id = p_id::text;
  return v;
end $$;

create or replace function pg_temp.pf_auth_denied()
returns boolean
language plpgsql as $$
begin
  begin
    set local role authenticated;
    perform public.portal_export_purge_expired(10);
    reset role;
    return false;
  exception when others then
    reset role;
    return sqlstate = '42501';
  end;
end $$;

-- ============================================================================
-- Storage bucket
-- ============================================================================

select is(
  (select count(*)::int from storage.buckets
    where id = 'portal-exports' and public = false),
  1,
  'storage: portal-exports bucket exists and is private');

select is(
  (select count(*)::int from pg_policies
    where schemaname = 'storage' and tablename = 'objects'
      and coalesce(qual, '') like '%portal-exports%'),
  0,
  'storage: no Storage policy targets portal-exports (deny-by-default)');

-- ============================================================================
-- Retention purge
-- ============================================================================

select pg_temp.pf_reset();
select pg_temp.pf_purge();
select is(
  pg_temp.pf_status('f0000000-0000-4000-8000-f00000000001'),
  'expired',
  'purge: an overdue ready job is marked expired');

select pg_temp.pf_reset();
select is(
  pg_temp.pf_returned_path('f0000000-0000-4000-8000-f00000000001'),
  'portal-exports/f1.csv',
  'purge: the expired job object path is returned for deletion');

select pg_temp.pf_reset();
select pg_temp.pf_purge();
select is(
  pg_temp.pf_status('f0000000-0000-4000-8000-f00000000002'),
  'ready',
  'purge: a job inside its retention window is untouched');

select pg_temp.pf_reset();
select pg_temp.pf_purge();
select is(
  pg_temp.pf_status('f0000000-0000-4000-8000-f00000000003'),
  'queued',
  'purge: a queued job is left to the worker');

select ok(
  pg_temp.pf_audit_count('f0000000-0000-4000-8000-f00000000001') >= 1,
  'purge: export.expired is audited for the expired job');

select ok(
  pg_temp.pf_auth_denied(),
  'purge: authenticated cannot execute the retention function');
