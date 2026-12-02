-- Phase I: dashboard contracts follow WEB_PORTAL_PLAN.md §3.3.7 / §7.
\set ON_ERROR_STOP on
begin;

do $$
declare v_id uuid := 'a0000000-0000-4000-8000-c00000000011';
begin
  insert into auth.users(id,phone,aud,created_at,updated_at)
  values(v_id,'+201000000111','authenticated',now(),now()) on conflict(id) do nothing;
  insert into public.portal_users(id,display_name,role,is_active)
  values(v_id,'Phase I Dashboard Owner','owner',true)
  on conflict(id) do update set role='owner',is_active=true;
end $$;

select plan(34);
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
  v := public.portal_dashboard_summary(current_date,current_date);
  reset role;
  return v;
end $$;

select ok(jsonb_typeof(pg_temp.phase_i_summary()->'cards')='array','summary contains metric cards');
select ok((pg_temp.phase_i_summary()->'cards') @> '[{"id":"disputes_active","min_group_size":10}]'::jsonb,
  'patient-derived cards carry the suppression threshold');
select ok(pg_temp.phase_i_summary()::text !~ 'reporter_id|phone_e164|push_tokens|user_id',
  'summary excludes patient identifiers and staff contact fields');
select ok((pg_temp.phase_i_summary()->'cards') @> '[{"id":"verification_median_hours"},{"id":"stock_active_pairs"},{"id":"disputes_rate"},{"id":"disputes_pair_coverage"},{"id":"disputes_by_reason"},{"id":"alerts_push_coverage"},{"id":"curation_release_checksums"}]'::jsonb,
  'summary includes the remaining planned metric cards');
select ok((select bool_and(c ? 'as_of' and c ? 'lag_minutes' and c ? 'eligible_definition')
  from jsonb_array_elements(pg_temp.phase_i_summary()->'cards') c),
  'every summary card documents freshness and eligibility');

insert into public.pharmacies(id,name,address,phone,latitude,longitude,is_verified)
values('phase-i-dashboard-fixture','Phase I dashboard fixture','Test address','+201000000119',30,31,true)
on conflict(id) do nothing;
delete from public.pharmacy_disputes;
delete from public.alert_events;

create or replace function pg_temp.phase_i_seed_disputes(p_count integer,p_small_reason integer default 0)
returns void language plpgsql as $$
begin
  delete from public.pharmacy_disputes where pharmacy_id='phase-i-dashboard-fixture';
  insert into public.pharmacy_disputes(client_dispute_id,pharmacy_id,medicine_id,reason,reporter_id,reported_at)
  select gen_random_uuid(),'phase-i-dashboard-fixture','phase-i-medicine-'||g,
    case when g>p_count-p_small_reason then 'closed'::public.dispute_reason else 'not_there'::public.dispute_reason end,
    'phase-i-reporter-'||lpad(g::text,16,'0'),now()
  from generate_series(1,p_count) g;
end $$;

create or replace function pg_temp.phase_i_seed_alerts(p_count integer,p_seen integer,p_push integer,p_older integer default 0)
returns void language plpgsql as $$
begin
  delete from public.alert_events;
  delete from public.push_tokens;
  insert into auth.users(id,aud,created_at,updated_at)
  select md5('phase-i-alert-'||g)::uuid,'authenticated',now(),now()
    from generate_series(1,p_count+p_older) g on conflict(id) do nothing;
  insert into public.alert_events(user_id,medicine_id,medicine_name,pharmacy_id,pharmacy_name,fired_at,seen)
  select md5('phase-i-alert-'||g)::uuid,'phase-i-alert-medicine','Fixture medicine',
    'phase-i-dashboard-fixture','Fixture pharmacy',
    case when g>p_count then now()-interval '10 days' else now() end,
    g<=p_seen from generate_series(1,p_count+p_older) g;
  insert into public.push_tokens(user_id,token,platform)
  select md5('phase-i-alert-'||g)::uuid,'phase-i-push-token-'||g,'android'
    from generate_series(1,p_push) g;
end $$;

select pg_temp.phase_i_seed_disputes(1,0);
select ok((select (c->>'suppressed')::boolean and c->'value'='null'::jsonb and c->'numerator'='null'::jsonb and c->'denominator'='null'::jsonb and c->'coverage_pct'='null'::jsonb from jsonb_array_elements(pg_temp.phase_i_summary()->'cards') c where c->>'id'='disputes_active'),'dispute count 1 is fully suppressed');
select pg_temp.phase_i_seed_disputes(2,0);
select ok((select (c->>'suppressed')::boolean and c->'value'='null'::jsonb and c->'numerator'='null'::jsonb and c->'denominator'='null'::jsonb and c->'coverage_pct'='null'::jsonb from jsonb_array_elements(pg_temp.phase_i_summary()->'cards') c where c->>'id'='disputes_active'),'dispute count 2 is fully suppressed');
select pg_temp.phase_i_seed_disputes(3,0);
select ok((select (c->>'suppressed')::boolean and c->'value'='null'::jsonb and c->'numerator'='null'::jsonb and c->'denominator'='null'::jsonb and c->'coverage_pct'='null'::jsonb from jsonb_array_elements(pg_temp.phase_i_summary()->'cards') c where c->>'id'='disputes_active'),'dispute count 3 is fully suppressed');
select pg_temp.phase_i_seed_disputes(4,0);
select ok((select (c->>'suppressed')::boolean and c->'value'='null'::jsonb and c->'numerator'='null'::jsonb and c->'denominator'='null'::jsonb and c->'coverage_pct'='null'::jsonb from jsonb_array_elements(pg_temp.phase_i_summary()->'cards') c where c->>'id'='disputes_active'),'dispute count 4 is fully suppressed');
select pg_temp.phase_i_seed_disputes(5,0);
select ok((select (c->>'suppressed')::boolean and c->'value'='null'::jsonb and c->'numerator'='null'::jsonb and c->'denominator'='null'::jsonb and c->'coverage_pct'='null'::jsonb from jsonb_array_elements(pg_temp.phase_i_summary()->'cards') c where c->>'id'='disputes_active'),'dispute count 5 is fully suppressed');
select pg_temp.phase_i_seed_disputes(6,0);
select ok((select (c->>'suppressed')::boolean and c->'value'='null'::jsonb and c->'numerator'='null'::jsonb and c->'denominator'='null'::jsonb and c->'coverage_pct'='null'::jsonb from jsonb_array_elements(pg_temp.phase_i_summary()->'cards') c where c->>'id'='disputes_active'),'dispute count 6 is fully suppressed');
select pg_temp.phase_i_seed_disputes(7,0);
select ok((select (c->>'suppressed')::boolean and c->'value'='null'::jsonb and c->'numerator'='null'::jsonb and c->'denominator'='null'::jsonb and c->'coverage_pct'='null'::jsonb from jsonb_array_elements(pg_temp.phase_i_summary()->'cards') c where c->>'id'='disputes_active'),'dispute count 7 is fully suppressed');
select pg_temp.phase_i_seed_disputes(8,0);
select ok((select (c->>'suppressed')::boolean and c->'value'='null'::jsonb and c->'numerator'='null'::jsonb and c->'denominator'='null'::jsonb and c->'coverage_pct'='null'::jsonb from jsonb_array_elements(pg_temp.phase_i_summary()->'cards') c where c->>'id'='disputes_active'),'dispute count 8 is fully suppressed');
select pg_temp.phase_i_seed_disputes(9,0);
select ok((select (c->>'suppressed')::boolean and c->'value'='null'::jsonb and c->'numerator'='null'::jsonb and c->'denominator'='null'::jsonb and c->'coverage_pct'='null'::jsonb from jsonb_array_elements(pg_temp.phase_i_summary()->'cards') c where c->>'id'='disputes_active'),'dispute count 9 is fully suppressed');
select pg_temp.phase_i_seed_disputes(10,0);
select ok((select not (c->>'suppressed')::boolean and (c->>'value')::integer=10
  from jsonb_array_elements(pg_temp.phase_i_summary()->'cards') c
  where c->>'id'='disputes_active'),
  'dispute count 10 is shown');
select pg_temp.phase_i_seed_disputes(12,2);
select ok((select (c->>'suppressed')::boolean and c->'value'='null'::jsonb
  and (c->>'suppressed_groups')::integer>=1
  from jsonb_array_elements(pg_temp.phase_i_summary()->'cards') c
  where c->>'id'='disputes_active'),
  'complementary suppression hides a total that could reveal small reason groups');

create or replace function pg_temp.phase_i_dispute_series()
returns boolean language plpgsql as $$
declare r record;
begin
  perform set_config('request.jwt.claims','{"sub":"a0000000-0000-4000-8000-c00000000011","aal":"aal2"}',true);
  set local role authenticated;
  select * into r from public.portal_dashboard_timeseries('disputes_active',current_date,current_date,'day');
  reset role;
  return r.suppressed and r.value is null and r.numerator is null and r.denominator is null and r.coverage_pct is null;
end $$;
select pg_temp.phase_i_seed_disputes(2,0);
select ok(pg_temp.phase_i_dispute_series(),'a filtered daily bucket below 10 is fully suppressed');

select ok((select (c->>'suppressed')::boolean and c->'value'='null'::jsonb
  from jsonb_array_elements(pg_temp.phase_i_summary()->'cards') c where c->>'id'='alerts_created'),
  'zero alert denominator is suppressed instead of shown as zero');
select pg_temp.phase_i_seed_alerts(1,1,1);
select ok((select (c->>'suppressed')::boolean and c->'value'='null'::jsonb and c->'numerator'='null'::jsonb and c->'denominator'='null'::jsonb and c->'coverage_pct'='null'::jsonb from jsonb_array_elements(pg_temp.phase_i_summary()->'cards') c where c->>'id'='alerts_created'),'alert count 1 is fully suppressed');
select pg_temp.phase_i_seed_alerts(2,2,2);
select ok((select (c->>'suppressed')::boolean and c->'value'='null'::jsonb and c->'numerator'='null'::jsonb and c->'denominator'='null'::jsonb and c->'coverage_pct'='null'::jsonb from jsonb_array_elements(pg_temp.phase_i_summary()->'cards') c where c->>'id'='alerts_created'),'alert count 2 is fully suppressed');
select pg_temp.phase_i_seed_alerts(3,3,3);
select ok((select (c->>'suppressed')::boolean and c->'value'='null'::jsonb and c->'numerator'='null'::jsonb and c->'denominator'='null'::jsonb and c->'coverage_pct'='null'::jsonb from jsonb_array_elements(pg_temp.phase_i_summary()->'cards') c where c->>'id'='alerts_created'),'alert count 3 is fully suppressed');
select pg_temp.phase_i_seed_alerts(4,4,4);
select ok((select (c->>'suppressed')::boolean and c->'value'='null'::jsonb and c->'numerator'='null'::jsonb and c->'denominator'='null'::jsonb and c->'coverage_pct'='null'::jsonb from jsonb_array_elements(pg_temp.phase_i_summary()->'cards') c where c->>'id'='alerts_created'),'alert count 4 is fully suppressed');
select pg_temp.phase_i_seed_alerts(5,5,5);
select ok((select (c->>'suppressed')::boolean and c->'value'='null'::jsonb and c->'numerator'='null'::jsonb and c->'denominator'='null'::jsonb and c->'coverage_pct'='null'::jsonb from jsonb_array_elements(pg_temp.phase_i_summary()->'cards') c where c->>'id'='alerts_created'),'alert count 5 is fully suppressed');
select pg_temp.phase_i_seed_alerts(6,6,6);
select ok((select (c->>'suppressed')::boolean and c->'value'='null'::jsonb and c->'numerator'='null'::jsonb and c->'denominator'='null'::jsonb and c->'coverage_pct'='null'::jsonb from jsonb_array_elements(pg_temp.phase_i_summary()->'cards') c where c->>'id'='alerts_created'),'alert count 6 is fully suppressed');
select pg_temp.phase_i_seed_alerts(7,7,7);
select ok((select (c->>'suppressed')::boolean and c->'value'='null'::jsonb and c->'numerator'='null'::jsonb and c->'denominator'='null'::jsonb and c->'coverage_pct'='null'::jsonb from jsonb_array_elements(pg_temp.phase_i_summary()->'cards') c where c->>'id'='alerts_created'),'alert count 7 is fully suppressed');
select pg_temp.phase_i_seed_alerts(8,8,8);
select ok((select (c->>'suppressed')::boolean and c->'value'='null'::jsonb and c->'numerator'='null'::jsonb and c->'denominator'='null'::jsonb and c->'coverage_pct'='null'::jsonb from jsonb_array_elements(pg_temp.phase_i_summary()->'cards') c where c->>'id'='alerts_created'),'alert count 8 is fully suppressed');
select pg_temp.phase_i_seed_alerts(9,9,9);
select ok((select (c->>'suppressed')::boolean and c->'value'='null'::jsonb and c->'numerator'='null'::jsonb and c->'denominator'='null'::jsonb and c->'coverage_pct'='null'::jsonb from jsonb_array_elements(pg_temp.phase_i_summary()->'cards') c where c->>'id'='alerts_created'),'alert count 9 is fully suppressed');
select pg_temp.phase_i_seed_alerts(10,10,10,10);
select ok((select not (c->>'suppressed')::boolean and (c->>'value')::integer=10 from jsonb_array_elements(pg_temp.phase_i_summary()->'cards') c where c->>'id'='alerts_created'),'date filters exclude older alerts and show a 10-event daily count');
create or replace function pg_temp.phase_i_alert_seen_series()
returns boolean language plpgsql as $$
declare r record;
begin
  perform set_config('request.jwt.claims','{"sub":"a0000000-0000-4000-8000-c00000000011","aal":"aal2"}',true);
  set local role authenticated;
  select * into r from public.portal_dashboard_timeseries('alerts_seen',current_date,current_date,'day');
  reset role;
  return r.suppressed and r.value is null and r.numerator is null and r.denominator is null and r.coverage_pct is null;
end $$;
select pg_temp.phase_i_seed_alerts(10,8,10);
select ok(pg_temp.phase_i_alert_seen_series(),'daily alert seen series hides a complementary 8/10 split');
select is((select count(*) from pg_proc where pronamespace='public'::regnamespace
  and proname in ('portal_dashboard_summary','portal_dashboard_timeseries','portal_dashboard_coverage','portal_dashboard_pharmacy_table')
  and prosecdef),4::bigint,'all dashboard reads remain security definer');
select * from finish();
rollback;
