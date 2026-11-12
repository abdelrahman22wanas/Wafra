-- Phase A database tests (pgTAP).
-- Run with: supabase test db
begin;

create extension if not exists pgtap with schema extensions;

select plan(32);

-- Fixtures -----------------------------------------------------------------

insert into auth.users
  (id, email, phone, aud, role, raw_app_meta_data, raw_user_meta_data)
values
  ('11111111-1111-1111-1111-111111111111',
   'patient@test.local', '+201000000001',
   'authenticated', 'authenticated', '{}', '{}'),
  ('22222222-2222-2222-2222-222222222222',
   'pharmacist.a@test.local', '+201000000002',
   'authenticated', 'authenticated', '{}', '{}'),
  ('33333333-3333-3333-3333-333333333333',
   'pharmacist.b@test.local', '+201000000003',
   'authenticated', 'authenticated', '{}', '{}'),
  ('44444444-4444-4444-4444-444444444444',
   'pharmacist.unverified@test.local', '+201000000004',
   'authenticated', 'authenticated', '{}', '{}'),
  ('55555555-5555-5555-5555-555555555555',
   'portal.owner@test.local', '+201000000005',
   'authenticated', 'authenticated', '{}', '{}'),
  ('66666666-6666-6666-6666-666666666666',
   'portal.reviewer@test.local', '+201000000006',
   'authenticated', 'authenticated', '{}', '{}'),
  ('77777777-7777-7777-7777-777777777777',
   'approval.target@test.local', '+201000000007',
   'authenticated', 'authenticated', '{}', '{}'),
  ('88888888-8888-8888-8888-888888888888',
   'approval.stale@test.local', '+201000000008',
   'authenticated', 'authenticated', '{}', '{}');

update public.profiles
   set display_name = 'Patient One'
 where id = '11111111-1111-1111-1111-111111111111';

update public.profiles
   set display_name = 'Pharmacist A',
       role = 'pharmacist',
       role_confirmed_at = now(),
       pharmacy_id = 'ph_001',
       pharmacy_verified = true,
       pharmacy_verified_at = now()
 where id = '22222222-2222-2222-2222-222222222222';

update public.profiles
   set display_name = 'Pharmacist B',
       role = 'pharmacist',
       role_confirmed_at = now(),
       pharmacy_id = 'ph_002',
       pharmacy_verified = true,
       pharmacy_verified_at = now()
 where id = '33333333-3333-3333-3333-333333333333';

update public.profiles
   set display_name = 'Unverified Pharmacist',
       role = 'pharmacist',
       role_confirmed_at = now(),
       pharmacy_id = 'ph_001',
       pharmacy_verified = false
 where id = '44444444-4444-4444-4444-444444444444';

update public.profiles
   set display_name = 'Portal Owner'
 where id = '55555555-5555-5555-5555-555555555555';

update public.profiles
   set display_name = 'Portal Reviewer'
 where id = '66666666-6666-6666-6666-666666666666';

update public.profiles
   set display_name = 'Approval Target',
       role = 'pharmacist',
       role_confirmed_at = now(),
       pharmacy_verified = false
 where id = '77777777-7777-7777-7777-777777777777';

update public.profiles
   set display_name = 'Approval Stale Target',
       role = 'pharmacist',
       role_confirmed_at = now(),
       pharmacy_verified = false
 where id = '88888888-8888-8888-8888-888888888888';

insert into public.pharmacist_verification_requests
  (id, profile_id, pharmacy_id, status, source, note)
values
  ('dddddddd-dddd-dddd-dddd-dddddddddddd',
   '88888888-8888-8888-8888-888888888888',
   'ph_004', 'pending', 'request', 'Awaiting review');

insert into public.portal_users (id, role, display_name, mfa_enrolled)
values
  ('55555555-5555-5555-5555-555555555555', 'owner', 'Portal Owner', true),
  ('66666666-6666-6666-6666-666666666666', 'reviewer', 'Portal Reviewer', true);

-- Seed sanity --------------------------------------------------------------

select is(
  (select count(*) from public.pharmacies where is_mock),
  12::bigint,
  'seed contains 12 mock pharmacies'
);

select ok(
  exists (select 1 from pg_extension where extname = 'pgcrypto'),
  'pgcrypto extension is installed'
);

-- Test (a): anon cannot read portal_audit_log ------------------------------

select ok(
  (select relrowsecurity from pg_class
   where oid = 'public.portal_audit_log'::regclass),
  'RLS is enabled on portal_audit_log'
);

select is(
  (select count(*) from pg_policies
   where schemaname = 'public' and tablename = 'portal_audit_log'),
  0::bigint,
  'portal_audit_log has no policies'
);

set local role anon;

select throws_ok(
  'select * from public.portal_audit_log',
  '42501',
  null,
  'anon cannot read portal_audit_log'
);

reset role;

-- Test (b): patient cannot write pharmacy_stock_updates --------------------

select set_config(
  'request.jwt.claims',
  jsonb_build_object(
    'sub', '11111111-1111-1111-1111-111111111111',
    'role', 'authenticated',
    'aal', 'aal2'
  )::text,
  true
);
set local role authenticated;

select throws_ok(
  $$insert into public.pharmacy_stock_updates
      (client_update_id, pharmacy_id, medicine_id, status, source,
       confirmed_by_pharmacist, reported_at)
    values
      (gen_random_uuid(), 'ph_001', 'med_patient_test', 'in_stock',
       'pharmacist', true, now())$$,
  '42501',
  null,
  'patient cannot write pharmacy_stock_updates'
);

reset role;

-- Test (c): pharmacist A cannot write pharmacy B --------------------------

select set_config(
  'request.jwt.claims',
  jsonb_build_object(
    'sub', '22222222-2222-2222-2222-222222222222',
    'role', 'authenticated',
    'aal', 'aal2'
  )::text,
  true
);
set local role authenticated;

select lives_ok(
  $$insert into public.pharmacy_stock_updates
      (client_update_id, pharmacy_id, medicine_id, status, source,
       confirmed_by_pharmacist, reported_at)
    values
      (gen_random_uuid(), 'ph_001', 'med_pharmacist_a', 'in_stock',
       'pharmacist', true, now())$$,
  'pharmacist A can write pharmacy A'
);

select throws_ok(
  $$insert into public.pharmacy_stock_updates
      (client_update_id, pharmacy_id, medicine_id, status, source,
       confirmed_by_pharmacist, reported_at)
    values
      (gen_random_uuid(), 'ph_002', 'med_pharmacist_a_wrong', 'in_stock',
       'pharmacist', true, now())$$,
  '42501',
  null,
  'pharmacist A cannot write pharmacy B'
);

reset role;

-- Test (d): unverified pharmacist cannot write stock -----------------------

select set_config(
  'request.jwt.claims',
  jsonb_build_object(
    'sub', '44444444-4444-4444-4444-444444444444',
    'role', 'authenticated',
    'aal', 'aal2'
  )::text,
  true
);
set local role authenticated;

select throws_ok(
  $$insert into public.pharmacy_stock_updates
      (client_update_id, pharmacy_id, medicine_id, status, source,
       confirmed_by_pharmacist, reported_at)
    values
      (gen_random_uuid(), 'ph_001', 'med_unverified', 'in_stock',
       'pharmacist', true, now())$$,
  '42501',
  null,
  'unverified pharmacist cannot write stock'
);

reset role;

-- Verification requests are function-only too ------------------------------

select ok(
  (select relrowsecurity from pg_class
   where oid = 'public.pharmacist_verification_requests'::regclass),
  'RLS is enabled on pharmacist_verification_requests'
);

-- Test (e): repeated request_id returns the stored outcome and writes once -

select set_config(
  'request.jwt.claims',
  jsonb_build_object(
    'sub', '55555555-5555-5555-5555-555555555555',
    'role', 'authenticated',
    'aal', 'aal2'
  )::text,
  true
);
set local role authenticated;

select set_config(
  'test.approval_first',
  public.portal_approval_decide(
    '77777777-7777-7777-7777-777777777777',
    'approve',
    'ph_003',
    'Verified against submitted evidence',
    'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'
  )::text,
  true
);

select is(
  current_setting('test.approval_first', true)::jsonb ->> 'decision',
  'approve',
  'approval returns the approve decision'
);

select is(
  current_setting('test.approval_first', true)::jsonb ->> 'status',
  'approved',
  'approval returns the approved status'
);

select is(
  public.portal_approval_decide(
    '77777777-7777-7777-7777-777777777777',
    'approve',
    'ph_003',
    'Verified against submitted evidence',
    'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'
  ),
  current_setting('test.approval_first', true)::jsonb,
  'repeated request_id returns the stored outcome'
);

reset role;

select is(
  (select count(*)
   from public.portal_audit_log
   where request_id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'
     and action = 'approval.approved'),
  1::bigint,
  'repeated request_id writes the audit row once'
);

select ok(
  (select pharmacy_verified and pharmacy_id = 'ph_003'
   from public.profiles
   where id = '77777777-7777-7777-7777-777777777777'),
  'approval binds and verifies the pharmacist'
);

select is(
  (select count(*)
   from public.pharmacist_verification_requests
   where profile_id = '77777777-7777-7777-7777-777777777777'
     and status = 'approved'),
  1::bigint,
  'approval creates one approved request row'
);

-- Test (f1): portal_settings_get exposes the concurrency token -------------

select set_config(
  'request.jwt.claims',
  jsonb_build_object(
    'sub', '55555555-5555-5555-5555-555555555555',
    'role', 'authenticated',
    'aal', 'aal2'
  )::text,
  true
);
set local role authenticated;

select set_config(
  'test.settings_get',
  public.portal_settings_get('dashboard.min_group_size')::text,
  true
);

reset role;

select is(
  current_setting('test.settings_get', true)::jsonb,
  jsonb_build_object(
    'key', 'dashboard.min_group_size',
    'value', '10'::jsonb,
    'updated_at', (select updated_at from public.portal_settings
                   where key = 'dashboard.min_group_size')
  ),
  'portal_settings_get returns key, value and the stored updated_at'
);

-- Test (f2): stale settings expected_updated_at returns stale_row ----------

select set_config(
  'request.jwt.claims',
  jsonb_build_object(
    'sub', '55555555-5555-5555-5555-555555555555',
    'role', 'authenticated',
    'aal', 'aal2'
  )::text,
  true
);
set local role authenticated;

select throws_ok(
  format(
    'select public.portal_settings_set(%L, %L::jsonb, %L::uuid, %L::timestamptz)',
    'dashboard.min_group_size',
    '12',
    gen_random_uuid()::text,
    (now() - interval '1 hour')::text
  ),
  'P0001',
  'stale_row',
  'stale expected_updated_at returns stale_row'
);

reset role;

select is(
  (select value from public.portal_settings
   where key = 'dashboard.min_group_size'),
  '10'::jsonb,
  'stale settings write changes nothing'
);

-- Test (f3): stale approval decision returns stale_row and changes nothing --

select set_config(
  'test.stale_snapshot',
  (
    select jsonb_build_object(
      'audit_count',
        (select count(*) from public.portal_audit_log),
      'profile_count',
        (select count(*) from public.profiles),
      'request_count',
        (select count(*) from public.pharmacist_verification_requests),
      'portal_user_count',
        (select count(*) from public.portal_users),
      'profile_row',
        (select to_jsonb(p) from public.profiles p
          where p.id = '88888888-8888-8888-8888-888888888888'),
      'request_row',
        (select to_jsonb(r) from public.pharmacist_verification_requests r
          where r.id = 'dddddddd-dddd-dddd-dddd-dddddddddddd')
    )::text
  ),
  true
);

select set_config(
  'request.jwt.claims',
  jsonb_build_object(
    'sub', '55555555-5555-5555-5555-555555555555',
    'role', 'authenticated',
    'aal', 'aal2'
  )::text,
  true
);
set local role authenticated;

select lives_ok(
  $test$
  do $do$
  declare
    v_before  jsonb;
    v_after   jsonb;
    v_request jsonb;
  begin
    select public.portal_approval_detail(
      '88888888-8888-8888-8888-888888888888', null, null
    ) into v_before;

    begin
      perform public.portal_approval_decide(
        '88888888-8888-8888-8888-888888888888',
        'approve',
        'ph_004',
        'Stale decision test',
        'eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee',
        now() - interval '1 hour'
      );
      raise exception 'stale approval unexpectedly succeeded';
    exception
      when sqlstate 'P0001' then
        if sqlerrm <> 'stale_row' then
          raise exception 'expected stale_row, got %', sqlerrm;
        end if;
    end;

    select public.portal_approval_detail(
      '88888888-8888-8888-8888-888888888888', null, null
    ) into v_after;

    if jsonb_array_length(v_after -> 'audit')
       <> jsonb_array_length(v_before -> 'audit') then
      raise exception 'stale approval wrote an audit row';
    end if;

    select r into v_request
    from jsonb_array_elements(v_after -> 'requests') r
    where r ->> 'id' = 'dddddddd-dddd-dddd-dddd-dddddddddddd';

    if v_request is null
       or v_request ->> 'status' is distinct from 'pending'
       or v_request ->> 'pharmacy_id' is distinct from 'ph_004'
       or v_request ->> 'reviewed_at' is not null
       or v_request ->> 'review_note' is not null then
      raise exception 'stale approval changed the request: %', v_request;
    end if;

    if coalesce((v_after -> 'profile' ->> 'pharmacy_verified')::boolean, false)
       or (v_after -> 'profile' ->> 'pharmacy_id') is not null then
      raise exception 'stale approval changed the profile: %',
        v_after -> 'profile';
    end if;
  end
  $do$;
  $test$,
  'stale approval decision returns stale_row and changes nothing'
);

reset role;

select is(
  (
    select jsonb_build_object(
      'audit_count',
        (select count(*) from public.portal_audit_log),
      'profile_count',
        (select count(*) from public.profiles),
      'request_count',
        (select count(*) from public.pharmacist_verification_requests),
      'portal_user_count',
        (select count(*) from public.portal_users),
      'profile_row',
        (select to_jsonb(p) from public.profiles p
          where p.id = '88888888-8888-8888-8888-888888888888'),
      'request_row',
        (select to_jsonb(r) from public.pharmacist_verification_requests r
          where r.id = 'dddddddd-dddd-dddd-dddd-dddddddddddd')
    )
  ),
  current_setting('test.stale_snapshot', true)::jsonb,
  'raised stale_row leaves the audit log and fixture tables unchanged'
);

-- Test (g): portal_users RLS with no policy denies anon and authenticated --

select ok(
  (select relrowsecurity from pg_class
   where oid = 'public.portal_users'::regclass),
  'RLS is enabled on portal_users'
);

select is(
  (select count(*) from pg_policies
   where schemaname = 'public' and tablename = 'portal_users'),
  0::bigint,
  'portal_users has no policies'
);

set local role anon;

select throws_ok(
  'select * from public.portal_users',
  '42501',
  null,
  'anon cannot read portal_users'
);

reset role;

select set_config(
  'request.jwt.claims',
  jsonb_build_object(
    'sub', '55555555-5555-5555-5555-555555555555',
    'role', 'authenticated',
    'aal', 'aal2'
  )::text,
  true
);
set local role authenticated;

select throws_ok(
  'select * from public.portal_users',
  '42501',
  null,
  'authenticated cannot read portal_users without a grant'
);

reset role;

-- Append-only stock history ------------------------------------------------

select is(
  (select count(*) from pg_policies
   where schemaname = 'public'
     and tablename = 'pharmacy_stock_updates'
     and cmd in ('UPDATE', 'DELETE')),
  0::bigint,
  'pharmacy_stock_updates has no update/delete policy'
);

-- AAL enforcement ----------------------------------------------------------

select set_config(
  'request.jwt.claims',
  jsonb_build_object(
    'sub', '55555555-5555-5555-5555-555555555555',
    'role', 'authenticated',
    'aal', 'aal1'
  )::text,
  true
);
set local role authenticated;

select throws_ok(
  'select public.portal_me()',
  '42501',
  'mfa_required',
  'aal1 portal_me raises mfa_required'
);

select throws_ok(
  'select public.portal_has_permission(''portal.access'')',
  '42501',
  'permission denied for function portal_has_permission',
  'aal1 cannot execute the internal portal_has_permission helper'
);

reset role;

select lives_ok(
  $test$
  do $do$
  declare
    v_value_before   jsonb;
    v_updated_before timestamptz;
    v_audit_before   bigint;
    v_value_after    jsonb;
    v_updated_after  timestamptz;
    v_audit_after    bigint;
  begin
    select value, updated_at
      into v_value_before, v_updated_before
    from public.portal_settings
    where key = 'dashboard.min_group_size';

    select count(*) into v_audit_before from public.portal_audit_log;

    perform set_config(
      'request.jwt.claims',
      jsonb_build_object(
        'sub', '55555555-5555-5555-5555-555555555555',
        'role', 'authenticated',
        'aal', 'aal1'
      )::text,
      true
    );
    execute 'set local role authenticated';

    begin
      perform public.portal_settings_set(
        'dashboard.min_group_size',
        '12'::jsonb,
        gen_random_uuid()
      );
      raise exception 'aal1 settings write unexpectedly succeeded';
    exception
      when sqlstate '42501' then
        if sqlerrm <> 'mfa_required' then
          raise exception 'expected mfa_required, got %', sqlerrm;
        end if;
    end;

    execute 'reset role';

    select value, updated_at
      into v_value_after, v_updated_after
    from public.portal_settings
    where key = 'dashboard.min_group_size';

    select count(*) into v_audit_after from public.portal_audit_log;

    if v_value_after is distinct from v_value_before
       or v_updated_after is distinct from v_updated_before
       or v_audit_after <> v_audit_before then
      raise exception 'aal1 settings write changed data';
    end if;
  end
  $do$;
  $test$,
  'aal1 portal_settings_set raises mfa_required and changes nothing'
);

select set_config(
  'request.jwt.claims',
  jsonb_build_object(
    'sub', '55555555-5555-5555-5555-555555555555',
    'role', 'authenticated',
    'aal', 'aal2'
  )::text,
  true
);
set local role authenticated;

select is(
  (
    select array_agg(k order by k)
    from jsonb_object_keys(public.portal_me()) k
  ),
  array['display_name', 'id', 'is_active', 'mfa_enrolled', 'permissions', 'role'],
  'aal2 portal_me returns exactly the documented keys'
);

select lives_ok(
  'select * from public.portal_approvals_queue()',
  'aal2 portal_approvals_queue succeeds'
);

-- An inactive portal user cannot use portal permissions --------------------

reset role;

update public.portal_users
   set is_active = false
 where id = '55555555-5555-5555-5555-555555555555';

set local role authenticated;

select throws_ok(
  'select * from public.portal_approvals_queue()',
  '42501',
  'permission_denied',
  'aal2 inactive owner cannot read approvals queue'
);

reset role;

select * from finish();
rollback;
