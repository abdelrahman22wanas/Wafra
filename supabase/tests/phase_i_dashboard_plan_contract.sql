-- Phase I: dashboard contracts follow WEB_PORTAL_PLAN.md §3.3.7 / §7.
\set ON_ERROR_STOP on

do $$
declare v_id uuid := 'a0000000-0000-4000-8000-c00000000011';
begin
  insert into auth.users(id,phone,aud,created_at,updated_at)
  values(v_id,'+201000000111','authenticated',now(),now()) on conflict(id) do nothing;
  insert into public.portal_users(id,display_name,role,is_active)
  values(v_id,'Phase I Dashboard Owner','owner',true)
  on conflict(id) do update set role='owner',is_active=true;
end $$;

select plan(8);
select is(pg_get_function_result('public.portal_dashboard_summary(date,date)'::regprocedure),
  'jsonb','summary has the planned JSON contract');
select is(pg_get_function_result('public.portal_dashboard_timeseries(text,date,date,text)'::regprocedure),
  'TABLE(bucket_start date, value numeric, numerator numeric, denominator numeric, coverage_pct numeric, suppressed boolean, suppressed_groups integer)',
  'time series has daily coverage and suppression fields');
select is(pg_get_function_result('public.portal_dashboard_coverage()'::regprocedure),
  'TABLE(source text, latest_at timestamp with time zone, row_count bigint, eligible_count bigint, coverage_pct numeric, note text)',
  'coverage returns source freshness rows');
select is(pg_get_function_result('public.portal_dashboard_pharmacy_table(integer,integer)'::regprocedure),
  'TABLE(pharmacy_id text, name text, is_verified boolean, last_stock_at timestamp with time zone, active_pairs integer, hours_complete boolean)',
  'pharmacy table exposes operational fields only');

create or replace function pg_temp.phase_i_summary()
returns jsonb language plpgsql as $$
declare v jsonb;
begin
  perform set_config('request.jwt.claims','{"sub":"a0000000-0000-4000-8000-c00000000011","aal":"aal2"}',true);
  set local role authenticated;
  v := public.portal_dashboard_summary(current_date-6,current_date);
  reset role;
  return v;
end $$;

select ok(jsonb_typeof(pg_temp.phase_i_summary()->'cards')='array','summary contains metric cards');
select ok((pg_temp.phase_i_summary()->'cards') @> '[{"id":"disputes_active","min_group_size":10}]'::jsonb,
  'patient-derived cards carry the suppression threshold');
select ok(pg_temp.phase_i_summary()::text !~ 'reporter_id|phone_e164|push_tokens|user_id',
  'summary excludes patient identifiers and staff contact fields');
select is((select count(*) from pg_proc where pronamespace='public'::regnamespace
  and proname in ('portal_dashboard_summary','portal_dashboard_timeseries','portal_dashboard_coverage','portal_dashboard_pharmacy_table')
  and prosecdef),4::bigint,'all dashboard reads remain security definer');
select * from finish();
