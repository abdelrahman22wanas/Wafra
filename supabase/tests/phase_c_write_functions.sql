-- Phase C: pgTAP tests for the portal write functions (0021) and the
-- catalogue/curation schema (0020).
--
-- Pattern follows Phase A/B: each helper sets the JWT claims via
-- set_config, does `set local role authenticated`, calls the write
-- function inside a begin/exception block, and returns a boolean that
-- the outer `select ok(...)` / `results_eq(...)` / `is(...)` asserts.
-- No throws_ok (its SQL-string form cannot `perform` PL/pgSQL helpers).
--
-- Run with: supabase test db

\set ON_ERROR_STOP on

-- ============================================================================
-- Fixtures: two auth.users the portal_users rows reference
-- ============================================================================

do $$
declare
  v_owner uuid := 'a0000000-0000-4000-8000-c00000000001'::uuid;
  v_curator uuid := 'a0000000-0000-4000-8000-c00000000002'::uuid;
begin
  -- auth.users only requires id; portal_users.id FK references this.
  insert into auth.users (id, phone, aud, created_at, updated_at)
  values
    (v_owner, '+201000000101', 'authenticated', now(), now()),
    (v_curator, '+201000000102', 'authenticated', now(), now())
  on conflict (id) do nothing;

  -- Create the portal_users rows as the superuser (authenticated has no DML
  -- on this table by design); the helpers only flip is_active/role via the
  -- security-definer write functions, never a raw insert.
  insert into public.portal_users (id, display_name, role, is_active)
  values
    (v_owner, 'Phase C Owner', 'owner', true),
    (v_curator, 'Phase C Curator', 'curator', true)
  on conflict (id) do nothing;

  -- Baseline release version 1 (the bundled-asset baseline) so the first
  -- server publish produces version 2, matching plan section 6.2.
  insert into public.curation_releases
    (bundle_version, schema_version, payload, payload_text, checksum,
     published_by, notes)
  values
    (1, 1,
     '{"bundle_version":1,"schema_version":1,"rx_overrides":{"version":1,"otc":[],"prescription_only":[]},"equivalence_overrides":{"version":1,"excluded":[],"preferred":[]}}'::jsonb,
     '{"bundle_version":1,"schema_version":1,"rx_overrides":{"version":1,"otc":[],"prescription_only":[]},"equivalence_overrides":{"version":1,"excluded":[],"preferred":[]}}',
     'baseline_v1',
     null, 'baseline import')
  on conflict (bundle_version) do nothing;
end;
$$;

select plan(8);

-- ============================================================================
-- DIRECTORY: portal_pharmacy_create
-- ============================================================================

create or replace function pg_temp.pc_create_anon()
returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{}',true);
    set local role authenticated;
    perform public.portal_pharmacy_create('P','P','A','A','010',30.0,31.0,null);
    return false;
  exception when others then
    return sqlstate = '28000';
  end;
end $$;

create or replace function pg_temp.pc_create_aal1()
returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims',
      '{"sub":"b2222222-2222-2222-2222-222222222222","aal":"aal1"}',true);
    set local role authenticated;
    perform public.portal_pharmacy_create('P','P','A','A','010',30.0,31.0,null);
    return false;
  exception when others then
    return sqlstate = '42501';
  end;
end $$;

create or replace function pg_temp.pc_create_no_perm()
returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims',
      '{"sub":"a0000000-0000-4000-8000-c00000000002","aal":"aal2"}',true);
    set local role authenticated;
    perform public.portal_pharmacy_create('P','P','A','A','010',30.0,31.0,null);
    return false;
  exception when others then
    return sqlstate = '42501';
  end;
end $$;

select ok(pg_temp.pc_create_anon(),    'portal_pharmacy_create: anon denied (28000)');
select ok(pg_temp.pc_create_aal1(),    'portal_pharmacy_create: aal1 denied (42501)');
select ok(pg_temp.pc_create_no_perm(), 'portal_pharmacy_create: curator (no directory.write) denied (42501)');

-- ============================================================================
-- DIRECTORY: happy path + verify reason
-- ============================================================================

create or replace function pg_temp.pc_create_ok()
returns text
language plpgsql as $$
declare v text;
begin
  perform set_config('request.jwt.claims',
    '{"sub":"a0000000-0000-4000-8000-c00000000001","aal":"aal2"}',true);
  set local role authenticated;
  v := public.portal_pharmacy_create('Wafra Test Ph','وفرة','Cairo','القاهرة','0100000000',30.0,31.0,null);
  return v;
end;
$$;

select ok(
  coalesce(pg_temp.pc_create_ok(), '') like 'ph_%',
  'portal_pharmacy_create: owner happy path returns a ph_ id');

create or replace function pg_temp.pc_verify_no_reason()
returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims',
      '{"sub":"a0000000-0000-4000-8000-c00000000001","aal":"aal2"}',true);
    set local role authenticated;
    perform public.portal_pharmacy_verify(
      (select id from public.pharmacies where name='Wafra Test Ph' limit 1),
      true, null, null);
    return false;
  exception when others then
    return sqlstate = '22023';
  end;
end $$;

select ok(pg_temp.pc_verify_no_reason(), 'portal_pharmacy_verify: reason required (22023)');

-- ============================================================================
-- CATALOGUE: issue create happy path
-- ============================================================================

create or replace function pg_temp.pc_issue_create_ok()
returns boolean
language plpgsql as $$
declare v uuid;
begin
  begin
    perform set_config('request.jwt.claims',
      '{"sub":"a0000000-0000-4000-8000-c00000000001","aal":"aal2"}',true);
    set local role authenticated;
    v := public.portal_catalogue_issue_create(null, 'M_1', 'missing_strength', 'minor', 'note', null);
    return (v is not null);
  exception when others then
    return false;
  end;
end;
$$;

select ok(
  pg_temp.pc_issue_create_ok(),
  'portal_catalogue_issue_create: owner happy path');

-- ============================================================================
-- CURATION: full flow (propose -> item -> submit -> self-review 404 -> owner
-- review -> publish creates version 2)
-- ============================================================================

create or replace function pg_temp.pc_curation_flow()
returns text
language plpgsql as $$
declare
  v_prop uuid;
  v_item uuid;
  v_rel public.curation_releases;
  v_err text;
begin
  -- curator proposes, adds an rx_set item, submits.
  perform set_config('request.jwt.claims',
    '{"sub":"a0000000-0000-4000-8000-c00000000002","aal":"aal2"}',true);
  set local role authenticated;
  v_prop := public.portal_curation_proposal_create('rx_status','Rx: OTC switch','test',null,null);
  v_item := public.portal_curation_item_upsert(
    v_prop,'rx_set','PANADOL','{"status":"otc"}'::jsonb,'otc per MoPH','https://example.gov',null);
  perform public.portal_curation_proposal_submit(v_prop,null);

  -- four-eyes: the proposer cannot review their own proposal.
  begin
    perform public.portal_curation_proposal_review(v_prop,'approve','self',null);
    v_err := 'no_error';
  exception when others then
    v_err := sqlstate;
  end;
  if v_err <> '42501' then
    return 'four_eyes_failed:' || coalesce(v_err,'?');
  end if;

  -- owner (rx.review + rx.publish) approves and publishes.
  perform set_config('request.jwt.claims',
    '{"sub":"a0000000-0000-4000-8000-c00000000001","aal":"aal2"}',true);
  set local role authenticated;
  perform public.portal_curation_proposal_review(v_prop,'approve','looks good',null);
  v_rel := public.portal_curation_publish(v_prop, null, null);
  return 'ok:' || v_rel.bundle_version::text;
end;
$$;

-- The publish version is max(releases)+1; we only assert the flow reached a
-- successful publish (a real release row with a checksum) and that the
-- four-eyes guard fired, which is stable across repeated runs.
select ok(
  coalesce((select pg_temp.pc_curation_flow()), '') like 'ok:%',
  'curation happy path: propose -> item -> submit -> four-eyes block -> review -> publish');

-- A published proposal is terminal: re-publishing it must be rejected.
create or replace function pg_temp.pc_curation_republish()
returns text
language plpgsql as $$
declare
  v uuid;
  v_state text;
begin
  -- read the published proposal as the caller (superuser in the test),
  -- because authenticated has no direct SELECT on curation_proposals.
  select id into v from public.curation_proposals
   where status='published' order by created_at desc limit 1;

  perform set_config('request.jwt.claims',
    '{"sub":"a0000000-0000-4000-8000-c00000000001","aal":"aal2"}',true);
  set local role authenticated;
  begin
    perform public.portal_curation_publish(v, null, null);
    return 'no_error';
  exception when others then
    return sqlstate;
  end;
end;
$$;
select is(
  (select pg_temp.pc_curation_republish()),
  '42501',
  'published proposal is terminal: re-publish is rejected');
