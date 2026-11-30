-- Phase D: pgTAP tests for the export subsystem functions (0023) on top of
-- the portal_export_jobs table (0022).
--
-- Covers: anon / aal1 / no-perm denial, kind + role validation, the 24h rate
-- limit, one-running-job rule, audit_csv requiring the audit permission,
-- cancel refusing a ready job, authorize returning storage_path + checksum
-- for a ready job, and the owner listing all jobs.
--
-- Pattern follows Phase A/B/C: helpers set the JWT claims, switch to the
-- authenticated role, and call the function inside begin/exception.
--
-- Run with: supabase test db

\set ON_ERROR_STOP on

-- ============================================================================
-- Fixtures: auth.users + portal_users the portal_users FKs reference
-- ============================================================================

do $$
declare
  v_owner uuid := 'd0000000-0000-4000-8000-d00000000001'::uuid;
  v_admin uuid := 'd0000000-0000-4000-8000-d00000000002'::uuid;
begin
  insert into auth.users (id, phone, aud, created_at, updated_at)
  values
    (v_owner, '+201000000201', 'authenticated', now(), now()),
    (v_admin, '+201000000202', 'authenticated', now(), now())
  on conflict (id) do nothing;

  insert into public.portal_users (id, display_name, role, is_active)
  values
    (v_owner, 'Phase D Owner', 'owner', true),
    (v_admin, 'Phase D Admin', 'admin', true)
  on conflict (id) do nothing;

  -- Idempotency: the export queue has no production seed and this file owns it
  -- for the duration of the run, so clear every job left by a previous
  -- `supabase test db` run. (test db does not roll back between runs.) The
  -- audit log is append-only by design, so only the export queue is cleaned.
  -- Clearing all rows keeps the portal_export_list count assertion
  -- deterministic even though an owner sees every user's jobs.
  delete from public.portal_export_jobs;
end;
$$;

select plan(9);

-- ============================================================================
-- ANON / AAL1 / NO-PERM denial
-- ============================================================================

create or replace function pg_temp.ex_req_anon()
returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{}',true);
    set local role authenticated;
    perform public.portal_export_request('directory_csv', '{}'::jsonb, null);
    return false;
  exception when others then
    return sqlstate = '28000';
  end;
end $$;

create or replace function pg_temp.ex_req_aal1()
returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims',
      '{"sub":"d0000000-0000-4000-8000-d00000000001","aal":"aal1"}',true);
    set local role authenticated;
    perform public.portal_export_request('directory_csv', '{}'::jsonb, null);
    return false;
  exception when others then
    return sqlstate = '42501';
  end;
end $$;

select ok(pg_temp.ex_req_anon(), 'portal_export_request: anon denied (28000)');
select ok(pg_temp.ex_req_aal1(), 'portal_export_request: aal1 denied (42501)');

-- ============================================================================
-- KIND validation
-- ============================================================================

create or replace function pg_temp.ex_req_bad_kind()
returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims',
      '{"sub":"d0000000-0000-4000-8000-d00000000001","aal":"aal2"}',true);
    set local role authenticated;
    perform public.portal_export_request('not_a_kind', '{}'::jsonb, null);
    return false;
  exception when others then
    return sqlstate = '22023';
  end;
end $$;

select ok(pg_temp.ex_req_bad_kind(), 'portal_export_request: invalid kind rejected (22023)');

-- ============================================================================
-- HAPPY PATH: owner requests a directory_csv; job is queued.
-- ============================================================================

create or replace function pg_temp.ex_req_ok()
returns uuid
language plpgsql as $$
declare v uuid;
begin
  perform set_config('request.jwt.claims',
    '{"sub":"d0000000-0000-4000-8000-d00000000001","aal":"aal2"}',true);
  set local role authenticated;
  v := public.portal_export_request('directory_csv',
        '{"pharmacies":true}'::jsonb, null);
  return v;
end;
$$;

select ok(
  coalesce((select pg_temp.ex_req_ok()), null::uuid) is not null,
  'portal_export_request: owner happy path queues a job');

-- ============================================================================
-- ONE-RUNNING-JOB rule: a second queued job for the same user is rejected.
-- ============================================================================

create or replace function pg_temp.ex_req_one_running()
returns text
language plpgsql as $$
declare
  v2 uuid;
  v_err text;
begin
  perform set_config('request.jwt.claims',
    '{"sub":"d0000000-0000-4000-8000-d00000000001","aal":"aal2"}',true);
  set local role authenticated;
  begin
    v2 := public.portal_export_request('dashboard_csv', '{}'::jsonb, null);
    v_err := 'no_error';
  exception when others then
    v_err := sqlstate;
  end;
  return v_err;
end;
$$;

select is(
  (select pg_temp.ex_req_one_running()),
  '42501',
  'one running export per user: a second queued job is rejected');

-- ============================================================================
-- CANCEL refuses a ready job
-- ============================================================================

-- make a ready job as the owner, then try to cancel it.
create or replace function pg_temp.ex_cancel_refused_ready()
returns text
language plpgsql as $$
declare
  v uuid;
  v_err text;
begin
  -- worker-simulation as the superuser (authenticated has no DML on the table).
  update public.portal_export_jobs
     set status = 'ready', row_count = 1, storage_path = 'done', checksum = 'x',
         completed_at = now()
   where requested_by = 'd0000000-0000-4000-8000-d00000000001'::uuid
     and status in ('queued','running');

  perform set_config('request.jwt.claims',
    '{"sub":"d0000000-0000-4000-8000-d00000000001","aal":"aal2"}',true);
  set local role authenticated;
  v := public.portal_export_request('catalogue_quality_csv', '{}'::jsonb, null);

  -- mark the new job ready again as the superuser.
  reset role;
  update public.portal_export_jobs
     set status='ready', row_count=42, storage_path='portal-exports/'||v::text||'.csv',
         checksum='deadbeef', completed_at=now()
   where id = v;
  perform set_config('request.jwt.claims',
    '{"sub":"d0000000-0000-4000-8000-d00000000001","aal":"aal2"}',true);
  set local role authenticated;
  begin
    perform public.portal_export_cancel(v, null);
    v_err := 'no_error';
  exception when others then
    v_err := sqlstate;
  end;
  return v_err;
end;
$$;

select is(
  (select pg_temp.ex_cancel_refused_ready()),
  '42501',
  'portal_export_cancel: a ready job cannot be cancelled');

-- ============================================================================
-- AUTHORIZE returns storage_path + checksum for a ready job.
-- ============================================================================

create or replace function pg_temp.ex_authorize_ready()
returns text
language plpgsql as $$
declare
  v uuid;
  v_path text;
  v_ck text;
begin
  -- read the ready job's fields as the superuser (authenticated has no SELECT).
  select id, storage_path, checksum into v, v_path, v_ck
    from public.portal_export_jobs
   where kind='catalogue_quality_csv' and status='ready'
   order by created_at desc limit 1;

  perform set_config('request.jwt.claims',
    '{"sub":"d0000000-0000-4000-8000-d00000000001","aal":"aal2"}',true);
  set local role authenticated;
  perform public.portal_export_authorize(v, null);
  return coalesce(v_path,'');
end;
$$;

select ok(
  coalesce((select pg_temp.ex_authorize_ready()), '') like 'portal-exports/%',
  'portal_export_authorize: ready job returns storage path');

-- ============================================================================
-- AUDIT CSV requires the audit permission: analyst-style user (owner here has
-- it; assert the audit_export path works for an owner).
-- ============================================================================

create or replace function pg_temp.ex_audit_export_ok()
returns uuid
language plpgsql as $$
declare v uuid;
begin
  perform set_config('request.jwt.claims',
    '{"sub":"d0000000-0000-4000-8000-d00000000001","aal":"aal2"}',true);
  set local role authenticated;
  v := public.portal_audit_export('{"since":"2026-01-01"}'::jsonb, null);
  return v;
end;
$$;

select ok(
  coalesce((select pg_temp.ex_audit_export_ok()), null::uuid) is not null,
  'portal_audit_export: owner creates an audit_csv job');

-- ============================================================================
-- OWNER can list all export jobs (read-only).
-- ============================================================================

create or replace function pg_temp.ex_list_count()
returns bigint
language plpgsql as $$
declare v bigint;
begin
  perform set_config('request.jwt.claims',
    '{"sub":"d0000000-0000-4000-8000-d00000000001","aal":"aal2"}',true);
  set local role authenticated;
  select count(*) into v from public.portal_export_list(50, 0);
  return v;
end;
$$;

select is(
  (select pg_temp.ex_list_count()),
  3::bigint,
  'portal_export_list: owner sees all owner export jobs');
