-- Phase G: pgTAP tests for the catalogue mirror schema (0028).
--
-- Covers: the three tables exist with RLS on and no policies, child rows
-- cascade when a build is deleted, (build_id, metric_key) is unique, portal
-- roles cannot read the mirror directly, and the service role (the build
-- pipeline) can write it.

\set ON_ERROR_STOP on

select plan(8);

-- ============================================================================
-- Helpers
-- ============================================================================

create or replace function pg_temp.cg_cleanup()
returns void
language plpgsql as $$
begin
  reset role;
  delete from public.catalogue_builds
   where catalog_data_version between 999001 and 999099;
end $$;

create or replace function pg_temp.cg_insert_build(p_version int)
returns uuid
language plpgsql as $$
declare v uuid;
begin
  reset role;
  insert into public.catalogue_builds
    (catalog_data_version, schema_version, built_at, source_dataset)
  values (p_version, 3, now(), 'test-dataset')
  returning id into v;
  return v;
end $$;

create or replace function pg_temp.cg_cascade_count()
returns bigint
language plpgsql as $$
declare
  v_build uuid;
  v_metrics bigint;
  v_medicines bigint;
begin
  reset role;
  delete from public.catalogue_builds
   where catalog_data_version = 999002;
  v_build := pg_temp.cg_insert_build(999002);
  insert into public.catalogue_quality_metrics (build_id, metric_key, metric_value)
  values (v_build, 'missing_price', 4);
  insert into public.catalogue_medicines (build_id, medicine_id, name)
  values (v_build, 'med-1', 'Test Medicine');

  delete from public.catalogue_builds where id = v_build;

  select count(*) into v_metrics
    from public.catalogue_quality_metrics where build_id = v_build;
  select count(*) into v_medicines
    from public.catalogue_medicines where build_id = v_build;
  return v_metrics + v_medicines;
end $$;

create or replace function pg_temp.cg_duplicate_metric()
returns text
language plpgsql as $$
declare
  v_build uuid;
  v_err text;
begin
  reset role;
  delete from public.catalogue_builds where catalog_data_version = 999003;
  v_build := pg_temp.cg_insert_build(999003);
  insert into public.catalogue_quality_metrics (build_id, metric_key, metric_value)
  values (v_build, 'dup_key', 1);
  begin
    insert into public.catalogue_quality_metrics (build_id, metric_key, metric_value)
    values (v_build, 'dup_key', 2);
    v_err := 'no_error';
  exception when others then
    v_err := sqlstate;
  end;
  return v_err;
end $$;

create or replace function pg_temp.cg_portal_select(p_role text)
returns text
language plpgsql as $$
declare v_err text;
begin
  begin
    execute format('set local role %I', p_role);
    perform count(*) from public.catalogue_builds;
    reset role;
    v_err := 'no_error';
  exception when others then
    reset role;
    v_err := sqlstate;
  end;
  return v_err;
end $$;

create or replace function pg_temp.cg_service_can_write()
returns boolean
language plpgsql as $$
declare v_build uuid;
begin
  reset role;
  delete from public.catalogue_builds where catalog_data_version = 999004;
  begin
    set local role service_role;
    insert into public.catalogue_builds
      (catalog_data_version, schema_version, built_at)
    values (999004, 3, now())
    returning id into v_build;
    insert into public.catalogue_medicines (build_id, medicine_id, name)
    values (v_build, 'med-svc', 'Service Medicine');
    reset role;
    return true;
  exception when others then
    reset role;
    return false;
  end;
end $$;

-- ============================================================================
-- Schema shape
-- ============================================================================

select is(
  (select count(*)::int from pg_class c
     join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public'
      and c.relname in ('catalogue_builds', 'catalogue_quality_metrics',
                        'catalogue_medicines')
      and c.relkind = 'r'),
  3,
  'catalogue: the three mirror tables exist');

select is(
  (select count(*)::int from pg_class c
     join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public'
      and c.relname in ('catalogue_builds', 'catalogue_quality_metrics',
                        'catalogue_medicines')
      and c.relrowsecurity),
  3,
  'catalogue: RLS is enabled on all three tables');

select is(
  (select count(*)::int from pg_policies
    where schemaname = 'public'
      and tablename in ('catalogue_builds', 'catalogue_quality_metrics',
                        'catalogue_medicines')),
  0,
  'catalogue: no policies are defined (deny-by-default)');

-- ============================================================================
-- Constraints
-- ============================================================================

select pg_temp.cg_cleanup();
select is(
  pg_temp.cg_cascade_count(),
  0::bigint,
  'catalogue: deleting a build cascades to metrics and medicines');

select pg_temp.cg_cleanup();
select is(
  pg_temp.cg_duplicate_metric(),
  '23505',
  'catalogue: (build_id, metric_key) is unique');

-- ============================================================================
-- Privileges
-- ============================================================================

select is(
  pg_temp.cg_portal_select('authenticated'),
  '42501',
  'catalogue: authenticated cannot read the mirror directly');

select is(
  pg_temp.cg_portal_select('anon'),
  '42501',
  'catalogue: anon cannot read the mirror directly');

select ok(
  pg_temp.cg_service_can_write(),
  'catalogue: service_role can write the mirror');

select pg_temp.cg_cleanup();
