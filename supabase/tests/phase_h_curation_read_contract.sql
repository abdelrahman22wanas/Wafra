-- Phase H: curation read functions follow the JSONB contracts in §3.3.6.
-- Run with: supabase test db

\set ON_ERROR_STOP on

do $$
declare
  v_owner uuid := 'a0000000-0000-4000-8000-c00000000001';
  v_curator uuid := 'a0000000-0000-4000-8000-c00000000002';
  v_payload text := '{"bundle_version":1,"schema_version":1,"rx_overrides":{"version":1,"otc":[],"prescription_only":[]},"equivalence_overrides":{"version":1,"excluded":[],"preferred":[]}}';
begin
  delete from public.curation_proposals where title = 'Phase H read contract';
  insert into auth.users (id, phone, aud, created_at, updated_at)
  values
    (v_owner, '+201000000101', 'authenticated', now(), now()),
    (v_curator, '+201000000102', 'authenticated', now(), now())
  on conflict (id) do nothing;

  insert into public.portal_users (id, display_name, role, is_active)
  values
    (v_owner, 'Phase H Owner', 'owner', true),
    (v_curator, 'Phase H Curator', 'curator', true)
  on conflict (id) do nothing;

  if not exists (select 1 from public.curation_releases) then
    insert into public.curation_releases
      (bundle_version, schema_version, payload, payload_text, checksum, notes)
    values
      (1, 1, v_payload::jsonb, v_payload, 'phase_h_baseline', 'phase H baseline');
  end if;
end;
$$;

select plan(8);

create or replace function pg_temp.ph_create_proposal()
returns uuid
language plpgsql as $$
declare
  v_id uuid;
  v_base uuid;
begin
  reset role;
  select id into v_base from public.curation_releases
  order by bundle_version desc limit 1;
  perform set_config(
    'request.jwt.claims',
    '{"sub":"a0000000-0000-4000-8000-c00000000002","aal":"aal2"}',
    true
  );
  set local role authenticated;
  v_id := public.portal_curation_proposal_create(
    'rx_status', 'Phase H read contract', 'Read contract fixture', v_base, null
  );
  perform public.portal_curation_item_upsert(
    v_id, 'rx_set', 'TESTMED', '{"status":"otc"}'::jsonb,
    'Test-only source', 'https://example.test/source', null
  );
  reset role;
  return v_id;
end;
$$;

create or replace function pg_temp.ph_current()
returns jsonb
language plpgsql as $$
declare v jsonb;
begin
  reset role;
  perform set_config(
    'request.jwt.claims',
    '{"sub":"a0000000-0000-4000-8000-c00000000001","aal":"aal2"}',
    true
  );
  set local role authenticated;
  v := public.portal_curation_current_release();
  reset role;
  return v;
end;
$$;

create or replace function pg_temp.ph_diff(p_id uuid)
returns jsonb
language plpgsql as $$
declare v jsonb;
begin
  reset role;
  perform set_config(
    'request.jwt.claims',
    '{"sub":"a0000000-0000-4000-8000-c00000000001","aal":"aal2"}',
    true
  );
  set local role authenticated;
  v := public.portal_curation_diff(p_id);
  reset role;
  return v;
end;
$$;

create or replace function pg_temp.ph_no_permission()
returns boolean
language plpgsql as $$
begin
  reset role;
  begin
    perform set_config(
      'request.jwt.claims',
      '{"sub":"f0000000-0000-4000-8000-c00000000001","aal":"aal2"}',
      true
    );
    set local role authenticated;
    perform public.portal_curation_current_release();
    reset role;
    return false;
  exception when others then
    reset role;
    return sqlstate = '42501';
  end;
end;
$$;

create or replace function pg_temp.ph_anon_denied()
returns boolean
language plpgsql as $$
begin
  reset role;
  begin
    set local role anon;
    perform public.portal_curation_current_release();
    reset role;
    return false;
  exception when others then
    reset role;
    return sqlstate = '42501';
  end;
end;
$$;

select is(
  pg_get_function_result('public.portal_curation_current_release()'::regprocedure),
  'jsonb', 'current release RPC returns JSONB');
select is(
  pg_get_function_result('public.portal_curation_diff(uuid)'::regprocedure),
  'jsonb', 'proposal diff RPC returns JSONB');
select is(jsonb_typeof(pg_temp.ph_current()->'payload'), 'object',
  'current release returns release metadata and published payload');

create temporary table phase_h_fixture(proposal_id uuid);
insert into phase_h_fixture values (pg_temp.ph_create_proposal());

select ok(
  pg_temp.ph_diff((select proposal_id from phase_h_fixture))->'proposal'->>'id'
    = (select proposal_id::text from phase_h_fixture),
  'proposal diff includes proposal metadata');
select is(
  pg_temp.ph_diff((select proposal_id from phase_h_fixture))->'items'->0->>'match_key',
  'TESTMED', 'proposal diff includes its curation items');
select ok(
  (pg_temp.ph_diff((select proposal_id from phase_h_fixture))
    ->'proposed_payload'->'rx_overrides'->'otc') ? 'TESTMED',
  'proposal diff returns the resulting payload');
select ok(pg_temp.ph_no_permission(),
  'curation current release denies authenticated users without rx.read');
select ok(pg_temp.ph_anon_denied(),
  'curation current release is not executable by anon');
