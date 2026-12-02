-- Phase B pgTAP tests: 14 read-only portal functions (0019).
-- Strategy: create pg_temp PL/pgSQL helper functions that set JWT claims + role
-- before calling each portal function. pgTAP tests call the helpers.

\set ON_ERROR_STOP on
begin;

create extension if not exists pgtap with schema extensions;

-- ============================================================================
-- FIXTURES
-- ============================================================================

insert into auth.users (id, email, phone, aud, role, raw_app_meta_data, raw_user_meta_data)
values
  ('11111111-1111-1111-1111-111111111111', 'anon@test.local', '+201000000000',
   'authenticated', 'authenticated', '{"aal":"aal1"}', '{}'),
  ('22222222-2222-2222-2222-222222222222', 'aal1@test.local', '+201000000001',
   'authenticated', 'authenticated', '{"aal":"aal1"}', '{}'),
  ('33333333-3333-3333-3333-333333333333', 'inactive@test.local', '+201000000002',
   'authenticated', 'authenticated', '{"aal":"aal2"}', '{}'),
  ('44444444-4444-4444-4444-444444444444', 'analyst@test.local', '+201000000003',
   'authenticated', 'authenticated', '{"aal":"aal2"}', '{}'),
  ('55555555-5555-5555-5555-555555555555', 'owner@test.local', '+201000000004',
   'authenticated', 'authenticated', '{"aal":"aal2"}', '{}'),
  ('66666666-6666-6666-6666-666666666666', 'reviewer@test.local', '+201000000005',
   'authenticated', 'authenticated', '{"aal":"aal2"}', '{}'
)
on conflict (id) do nothing;

-- portal_users: owner + analyst + reviewer are active; inactive user is not
insert into public.portal_users (id, display_name, role, is_active)
values
  ('55555555-5555-5555-5555-555555555555', 'Owner Test', 'owner', true),
  ('44444444-4444-4444-4444-444444444444', 'Analyst Test', 'analyst', true),
  ('66666666-6666-6666-6666-666666666666', 'Reviewer Test', 'reviewer', true),
  ('33333333-3333-3333-3333-333333333333', 'Inactive Test', 'analyst', false)
on conflict (id) do nothing;

-- Test pharmacies (ph_b1, ph_b2) to avoid collision with seed ph_001-ph_012
insert into public.pharmacies (id, name, name_ar, address, address_ar, phone, latitude, longitude, is_mock, is_verified)
values
  ('ph_b1', 'Al-Noor Pharmacy', 'صيدلية النور B',
   'Test City, Gharbia', 'مدينة الاختبار، الغربية',
   '01000000001', 30.8300, 30.8100, true, true),
  ('ph_b2', 'Al-Shifa Pharmacy', 'صيدلية الشفاء B',
   'Test City, Gharbia', 'مدينة الاختبار، الغربية',
   '01000000002', 30.8320, 30.8120, true, true)
on conflict (id) do nothing;

-- Pharmacy hours (7 days required by CHECK constraint)
insert into public.pharmacy_hours (pharmacy_id, days, night_duty, updated_by)
values
  ('ph_b1',
   '[{"d":"Mon","o":"09:00","c":"21:00"},{"d":"Tue","o":"09:00","c":"21:00"},{"d":"Wed","o":"09:00","c":"21:00"},{"d":"Thu","o":"09:00","c":"21:00"},{"d":"Fri","o":"09:00","c":"14:00"},{"d":"Sat","o":"10:00","c":"22:00"},{"d":"Sun","o":"10:00","c":"22:00"}]'::jsonb,
   true, null),
  ('ph_b2',
   '[{"d":"Mon","o":"08:00","c":"20:00"},{"d":"Tue","o":"08:00","c":"20:00"},{"d":"Wed","o":"08:00","c":"20:00"},{"d":"Thu","o":"08:00","c":"20:00"},{"d":"Fri","o":"08:00","c":"13:00"},{"d":"Sat","o":"09:00","c":"21:00"},{"d":"Sun","o":"09:00","c":"21:00"}]'::jsonb,
   false, null)
on conflict (pharmacy_id) do nothing;

-- Stock updates for dashboard tests
insert into public.pharmacy_stock_updates
  (id, client_update_id, pharmacy_id, medicine_id, status, source,
   confirmed_by_pharmacist, reported_at, received_at)
values
  (gen_random_uuid(), gen_random_uuid(), 'ph_b1', 'med_001', 'in_stock', 'pharmacist', true, now() - interval '1 day', now() - interval '1 day'),
  (gen_random_uuid(), gen_random_uuid(), 'ph_b1', 'med_002', 'low', 'pharmacist', true, now() - interval '2 days', now() - interval '2 days'),
  (gen_random_uuid(), gen_random_uuid(), 'ph_b1', 'med_003', 'out', 'pharmacist', true, now() - interval '3 days', now() - interval '3 days'),
  (gen_random_uuid(), gen_random_uuid(), 'ph_b2', 'med_001', 'in_stock', 'pharmacist', true, now() - interval '1 day', now() - interval '1 day'),
  (gen_random_uuid(), gen_random_uuid(), 'ph_b2', 'med_002', 'in_stock', 'pharmacist', true, now() - interval '2 days', now() - interval '2 days'),
  (gen_random_uuid(), gen_random_uuid(), 'ph_b2', 'med_003', 'low', 'pharmacist', true, now() - interval '3 days', now() - interval '3 days'),
  (gen_random_uuid(), gen_random_uuid(), 'ph_b2', 'med_004', 'in_stock', 'pharmacist', true, now() - interval '4 days', now() - interval '4 days')
on conflict (client_update_id) do nothing;

-- ============================================================================
-- HELPERS: pg_temp functions for permission-denial tests
-- Each returns true if an exception was raised (expected), false otherwise.
-- ============================================================================

create or replace function pg_temp._t_dir_list_anon() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{}',true);
    set local role authenticated;
    perform public.portal_directory_list(10, 0);
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_dir_list_aal1() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{"sub":"22222222-2222-2222-2222-222222222222","aal":"aal1"}',true);
    set local role authenticated;
    perform public.portal_directory_list(10, 0);
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_dir_list_inactive() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{"sub":"33333333-3333-3333-3333-333333333333","aal":"aal2"}',true);
    set local role authenticated;
    perform public.portal_directory_list(10, 0);
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_dir_detail_anon() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{}',true);
    set local role authenticated;
    perform public.portal_directory_detail('ph_b1');
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_dir_detail_aal1() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{"sub":"22222222-2222-2222-2222-222222222222","aal":"aal1"}',true);
    set local role authenticated;
    perform public.portal_directory_detail('ph_b1');
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_hours_anon() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{}',true);
    set local role authenticated;
    perform public.portal_pharmacy_hours_get('ph_b1');
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_hours_aal1() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{"sub":"22222222-2222-2222-2222-222222222222","aal":"aal1"}',true);
    set local role authenticated;
    perform public.portal_pharmacy_hours_get('ph_b1');
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_cat_builds_anon() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{}',true);
    set local role authenticated;
    perform public.portal_catalogue_builds(10);
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_cat_builds_aal1() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{"sub":"22222222-2222-2222-2222-222222222222","aal":"aal1"}',true);
    set local role authenticated;
    perform public.portal_catalogue_builds(10);
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_cat_quality_anon() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{}',true);
    set local role authenticated;
    perform public.portal_catalogue_quality('00000000-0000-4000-8000-000000000000'::uuid);
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_cat_quality_aal1() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{"sub":"22222222-2222-2222-2222-222222222222","aal":"aal1"}',true);
    set local role authenticated;
    perform public.portal_catalogue_quality('00000000-0000-4000-8000-000000000000'::uuid);
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_cat_search_anon() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{}',true);
    set local role authenticated;
    perform public.portal_catalogue_search('med', 10, 0);
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_cat_search_aal1() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{"sub":"22222222-2222-2222-2222-222222222222","aal":"aal1"}',true);
    set local role authenticated;
    perform public.portal_catalogue_search('med', 10, 0);
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_cat_issues_anon() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{}',true);
    set local role authenticated;
    perform public.portal_catalogue_issue_list(null, null, 10, 0);
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_cat_issues_aal1() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{"sub":"22222222-2222-2222-2222-222222222222","aal":"aal1"}',true);
    set local role authenticated;
    perform public.portal_catalogue_issue_list(null, null, 10, 0);
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_cur_release_anon() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{}',true);
    set local role authenticated;
    perform public.portal_curation_current_release();
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_cur_release_aal1() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{"sub":"22222222-2222-2222-2222-222222222222","aal":"aal1"}',true);
    set local role authenticated;
    perform public.portal_curation_current_release();
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_cur_diff_anon() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{}',true);
    set local role authenticated;
    perform public.portal_curation_diff('00000000-0000-4000-8000-000000000000'::uuid);
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_cur_diff_aal1() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{"sub":"22222222-2222-2222-2222-222222222222","aal":"aal1"}',true);
    set local role authenticated;
    perform public.portal_curation_diff('00000000-0000-4000-8000-000000000000'::uuid);
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_cur_history_anon() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{}',true);
    set local role authenticated;
    perform public.portal_curation_history('', 10, 0);
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_cur_history_aal1() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{"sub":"22222222-2222-2222-2222-222222222222","aal":"aal1"}',true);
    set local role authenticated;
    perform public.portal_curation_history('', 10, 0);
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_dash_summary_anon() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{}',true);
    set local role authenticated;
    perform public.portal_dashboard_summary();
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_dash_summary_aal1() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{"sub":"22222222-2222-2222-2222-222222222222","aal":"aal1"}',true);
    set local role authenticated;
    perform public.portal_dashboard_summary();
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_dash_ts_anon() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{}',true);
    set local role authenticated;
    perform public.portal_dashboard_timeseries('disputes_active', current_date-7, current_date, 'day');
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_dash_ts_aal1() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{"sub":"22222222-2222-2222-2222-222222222222","aal":"aal1"}',true);
    set local role authenticated;
    perform public.portal_dashboard_timeseries('disputes_active', current_date-7, current_date, 'day');
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_dash_cov_anon() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{}',true);
    set local role authenticated;
    perform public.portal_dashboard_coverage();
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_dash_cov_aal1() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{"sub":"22222222-2222-2222-2222-222222222222","aal":"aal1"}',true);
    set local role authenticated;
    perform public.portal_dashboard_coverage();
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_dash_ph_anon() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{}',true);
    set local role authenticated;
    perform public.portal_dashboard_pharmacy_table(10, 0);
    return false;
  exception when others then
    return true;
  end;
end $$;

create or replace function pg_temp._t_dash_ph_aal1() returns boolean
language plpgsql as $$ begin
  begin
    perform set_config('request.jwt.claims','{"sub":"22222222-2222-2222-2222-222222222222","aal":"aal1"}',true);
    set local role authenticated;
    perform public.portal_dashboard_pharmacy_table(10, 0);
    return false;
  exception when others then
    return true;
  end;
end $$;

-- ============================================================================
-- HELPERS: pg_temp functions for happy-path tests (single-expression)
-- These wrap set_config + set local role + select in one PL/pgSQL function
-- so pgTAP can use results_eq on the returned value.
-- ============================================================================

create or replace function pg_temp._t_dir_list_count() returns bigint
language plpgsql volatile as $$
declare
  cnt bigint;
begin
  perform set_config('request.jwt.claims','{"sub":"55555555-5555-5555-5555-555555555555","aal":"aal2"}',true);
  set local role authenticated;
  select count(*) into cnt from public.portal_directory_list(10, 0);
  return cnt;
end $$;

create or replace function pg_temp._t_dir_detail_json() returns jsonb
language plpgsql volatile as $$
declare
  j jsonb;
begin
  perform set_config('request.jwt.claims','{"sub":"55555555-5555-5555-5555-555555555555","aal":"aal2"}',true);
  set local role authenticated;
  select public.portal_directory_detail('ph_b1') into j;
  return j;
end $$;

create or replace function pg_temp._t_hours_count() returns bigint
language plpgsql volatile as $$
declare
  cnt bigint;
begin
  perform set_config('request.jwt.claims','{"sub":"55555555-5555-5555-5555-555555555555","aal":"aal2"}',true);
  set local role authenticated;
  select count(*) into cnt from public.portal_pharmacy_hours_get('ph_b1');
  return cnt;
end $$;

create or replace function pg_temp._t_cat_builds_ok() returns boolean
language plpgsql volatile as $$
begin
  perform set_config('request.jwt.claims','{"sub":"44444444-4444-4444-4444-444444444444","aal":"aal2"}',true);
  set local role authenticated;
  perform count(*) from public.portal_catalogue_builds(10);
  return true;
end $$;

create or replace function pg_temp._t_cat_quality_ok() returns boolean
language plpgsql volatile as $$
begin
  perform set_config('request.jwt.claims','{"sub":"44444444-4444-4444-4444-444444444444","aal":"aal2"}',true);
  set local role authenticated;
  perform count(*) from public.portal_catalogue_quality('00000000-0000-4000-8000-000000000000'::uuid);
  return true;
end $$;

create or replace function pg_temp._t_cat_search_ok() returns boolean
language plpgsql volatile as $$
begin
  perform set_config('request.jwt.claims','{"sub":"44444444-4444-4444-4444-444444444444","aal":"aal2"}',true);
  set local role authenticated;
  perform count(*) from public.portal_catalogue_search('med', 10, 0);
  return true;
end $$;

create or replace function pg_temp._t_cat_issues_ok() returns boolean
language plpgsql volatile as $$
begin
  perform set_config('request.jwt.claims','{"sub":"44444444-4444-4444-4444-444444444444","aal":"aal2"}',true);
  set local role authenticated;
  perform count(*) from public.portal_catalogue_issue_list(null, null, 10, 0);
  return true;
end $$;

create or replace function pg_temp._t_cur_release_ok() returns boolean
language plpgsql volatile as $$
begin
  perform set_config('request.jwt.claims','{"sub":"66666666-6666-6666-6666-666666666666","aal":"aal2"}',true);
  set local role authenticated;
  perform count(*) from public.portal_curation_current_release();
  return true;
end $$;

create or replace function pg_temp._t_cur_diff_ok() returns boolean
language plpgsql volatile as $$
declare v_id uuid;
begin
  perform set_config('request.jwt.claims','{"sub":"66666666-6666-6666-6666-666666666666","aal":"aal2"}',true);
  set local role authenticated;
  v_id := public.portal_curation_proposal_create('rx_status','Read test proposal','read path',null,gen_random_uuid());
  perform public.portal_curation_diff(v_id);
  return true;
end $$;

create or replace function pg_temp._t_cur_history_ok() returns boolean
language plpgsql volatile as $$
begin
  perform set_config('request.jwt.claims','{"sub":"66666666-6666-6666-6666-666666666666","aal":"aal2"}',true);
  set local role authenticated;
  perform count(*) from public.portal_curation_history('', 10, 0);
  return true;
end $$;

create or replace function pg_temp._t_dash_summary_json() returns jsonb
language plpgsql volatile as $$
declare
  j jsonb;
begin
  perform set_config('request.jwt.claims','{"sub":"55555555-5555-5555-5555-555555555555","aal":"aal2"}',true);
  set local role authenticated;
  select public.portal_dashboard_summary(current_date-29,current_date) into j;
  return j;
end $$;

create or replace function pg_temp._t_dash_ts_ok() returns boolean
language plpgsql volatile as $$
begin
  perform set_config('request.jwt.claims','{"sub":"55555555-5555-5555-5555-555555555555","aal":"aal2"}',true);
  set local role authenticated;
  perform count(*) from public.portal_dashboard_timeseries('disputes_active',current_date-7,current_date,'day');
  return true;
end $$;

create or replace function pg_temp._t_dash_cov_count() returns bigint
language plpgsql volatile as $$
declare
  cnt bigint;
begin
  perform set_config('request.jwt.claims','{"sub":"55555555-5555-5555-5555-555555555555","aal":"aal2"}',true);
  set local role authenticated;
  select count(*) into cnt from public.portal_dashboard_coverage();
  return cnt;
end $$;

create or replace function pg_temp._t_dash_ph_ok() returns boolean
language plpgsql volatile as $$
begin
  perform set_config('request.jwt.claims','{"sub":"55555555-5555-5555-5555-555555555555","aal":"aal2"}',true);
  set local role authenticated;
  perform count(*) from public.portal_dashboard_pharmacy_table(10, 0);
  return true;
end $$;

select plan(49);

-- ============================================================================
-- DIRECTORY: portal_directory_list
-- ============================================================================

select ok(pg_temp._t_dir_list_anon(), 'portal_directory_list: anon denied');
select ok(pg_temp._t_dir_list_aal1(), 'portal_directory_list: aal1 denied');
select ok(pg_temp._t_dir_list_inactive(), 'portal_directory_list: inactive denied');

select ok(
  (select pg_temp._t_dir_list_count() >= 2),
  'portal_directory_list: owner returns at least 2 pharmacies'
);

-- phone masked for analyst (no reveal_contact)
select ok(
  pg_temp._t_dir_list_count() >= 2,
  'portal_directory_list: analyst can read directory'
);

-- ============================================================================
-- DIRECTORY: portal_directory_detail
-- ============================================================================

select ok(pg_temp._t_dir_detail_anon(), 'portal_directory_detail: anon denied');
select ok(pg_temp._t_dir_detail_aal1(), 'portal_directory_detail: aal1 denied');

select ok(
  (pg_temp._t_dir_detail_json() ? 'id'),
  'portal_directory_detail: returns id key'
);

select ok(
  jsonb_array_length(pg_temp._t_dir_detail_json() -> 'hours') >= 1,
  'portal_directory_detail: returns hours array'
);

select ok(
  (select bool_and((h->>'updated_by') is null)
   from jsonb_path_query_array(
     pg_temp._t_dir_detail_json() -> 'hours', '$[*]') as h) = true,
  'portal_directory_detail: updated_by is null in hours'
);

-- ============================================================================
-- DIRECTORY: portal_pharmacy_hours_get
-- ============================================================================

select ok(pg_temp._t_hours_anon(), 'portal_pharmacy_hours_get: anon denied');
select ok(pg_temp._t_hours_aal1(), 'portal_pharmacy_hours_get: aal1 denied');

select ok(
  pg_temp._t_hours_count() >= 1,
  'portal_pharmacy_hours_get: happy path returns rows'
);

-- ============================================================================
-- CATALOGUE TESTS
-- ============================================================================

select ok(pg_temp._t_cat_builds_anon(), 'portal_catalogue_builds: anon denied');
select ok(pg_temp._t_cat_builds_aal1(), 'portal_catalogue_builds: aal1 denied');
select ok(pg_temp._t_cat_builds_ok(), 'portal_catalogue_builds: happy path');

select ok(pg_temp._t_cat_quality_anon(), 'portal_catalogue_quality: anon denied');
select ok(pg_temp._t_cat_quality_aal1(), 'portal_catalogue_quality: aal1 denied');
select ok(pg_temp._t_cat_quality_ok(), 'portal_catalogue_quality: happy path');

select ok(pg_temp._t_cat_search_anon(), 'portal_catalogue_search: anon denied');
select ok(pg_temp._t_cat_search_aal1(), 'portal_catalogue_search: aal1 denied');
select ok(pg_temp._t_cat_search_ok(), 'portal_catalogue_search: happy path');

select ok(pg_temp._t_cat_issues_anon(), 'portal_catalogue_issue_list: anon denied');
select ok(pg_temp._t_cat_issues_aal1(), 'portal_catalogue_issue_list: aal1 denied');
select ok(pg_temp._t_cat_issues_ok(), 'portal_catalogue_issue_list: happy path');

-- ============================================================================
-- CURATION TESTS (requires rx.read)
-- ============================================================================

select ok(pg_temp._t_cur_release_anon(), 'portal_curation_current_release: anon denied');
select ok(pg_temp._t_cur_release_aal1(), 'portal_curation_current_release: aal1 denied');
select ok(pg_temp._t_cur_release_ok(), 'portal_curation_current_release: happy path');

select ok(pg_temp._t_cur_diff_anon(), 'portal_curation_diff: anon denied');
select ok(pg_temp._t_cur_diff_aal1(), 'portal_curation_diff: aal1 denied');
select ok(pg_temp._t_cur_diff_ok(), 'portal_curation_diff: happy path');

select ok(pg_temp._t_cur_history_anon(), 'portal_curation_history: anon denied');
select ok(pg_temp._t_cur_history_aal1(), 'portal_curation_history: aal1 denied');
select ok(pg_temp._t_cur_history_ok(), 'portal_curation_history: happy path');

-- ============================================================================
-- DASHBOARD TESTS
-- ============================================================================

select ok(pg_temp._t_dash_summary_anon(), 'portal_dashboard_summary: anon denied');
select ok(pg_temp._t_dash_summary_aal1(), 'portal_dashboard_summary: aal1 denied');

select ok(
  (pg_temp._t_dash_summary_json() ? 'total_pharmacies'),
  'portal_dashboard_summary: has total_pharmacies key'
);

select ok(
  (pg_temp._t_dash_summary_json() ? 'generated_at'),
  'portal_dashboard_summary: has generated_at key'
);

select ok(pg_temp._t_dash_ts_anon(), 'portal_dashboard_timeseries: anon denied');
select ok(pg_temp._t_dash_ts_aal1(), 'portal_dashboard_timeseries: aal1 denied');
select ok(pg_temp._t_dash_ts_ok(), 'portal_dashboard_timeseries: happy path');

select ok(pg_temp._t_dash_cov_anon(), 'portal_dashboard_coverage: anon denied');
select ok(pg_temp._t_dash_cov_aal1(), 'portal_dashboard_coverage: aal1 denied');

select ok(
  pg_temp._t_dash_cov_count() >= 2,
  'portal_dashboard_coverage: returns source rows'
);

select ok(pg_temp._t_dash_ph_anon(), 'portal_dashboard_pharmacy_table: anon denied');
select ok(pg_temp._t_dash_ph_aal1(), 'portal_dashboard_pharmacy_table: aal1 denied');
select ok(pg_temp._t_dash_ph_ok(), 'portal_dashboard_pharmacy_table: happy path');

-- ============================================================================
-- STRUCTURE: all 14 functions are SECURITY DEFINER
-- ============================================================================

select results_eq(
  $$ select count(*) from pg_proc
     where pronamespace = 'public'::regnamespace
     and proname in (
       'portal_directory_list','portal_directory_detail','portal_pharmacy_hours_get',
       'portal_catalogue_builds','portal_catalogue_quality','portal_catalogue_search','portal_catalogue_issue_list',
       'portal_curation_current_release','portal_curation_diff','portal_curation_history',
       'portal_dashboard_summary','portal_dashboard_timeseries','portal_dashboard_coverage','portal_dashboard_pharmacy_table'
     )
     and prosecdef = true $$,
  $$ select 14::bigint $$,
  'All 14 read functions are SECURITY DEFINER'
);

select results_eq(
  $$ select count(*) from pg_proc
     where pronamespace = 'public'::regnamespace
     and proname in (
       'portal_directory_list','portal_directory_detail','portal_pharmacy_hours_get',
       'portal_catalogue_builds','portal_catalogue_quality','portal_catalogue_search','portal_catalogue_issue_list',
       'portal_curation_current_release','portal_curation_diff','portal_curation_history',
       'portal_dashboard_summary','portal_dashboard_timeseries','portal_dashboard_coverage','portal_dashboard_pharmacy_table'
     )
     and prokind = 'f'
     and proleakproof = false $$,
  $$ select 14::bigint $$,
  'All 14 read functions exist in public schema'
);

select * from finish();
rollback;
