-- Phase K: catalogue quality coverage uses schema-versioned expected keys.
\set ON_ERROR_STOP on
begin;

do $$
declare v_owner uuid := 'a0000000-0000-4000-8000-c00000000012';
begin
  insert into auth.users(id,phone,aud,created_at,updated_at)
  values(v_owner,'+201000000112','authenticated',now(),now())
  on conflict(id) do nothing;
  insert into public.portal_users(id,display_name,role,is_active)
  values(v_owner,'Phase K Catalogue Owner','owner',true)
  on conflict(id) do update set role='owner',is_active=true;
  delete from public.catalogue_builds where catalog_data_version in (909202,909203);
end $$;

insert into public.catalogue_builds
  (id,catalog_data_version,schema_version,built_at,row_count,manifest)
values
  ('a0000000-0000-4000-8000-000000000012',909202,2,now(),90,'{}'::jsonb);

insert into public.catalogue_quality_metrics
  (build_id,metric_key,metric_value,denominator,share,measured,note)
values
  ('a0000000-0000-4000-8000-000000000012','source_rows',100,100,1,true,null),
  ('a0000000-0000-4000-8000-000000000012','kept_rows',90,100,0.9,true,null),
  ('a0000000-0000-4000-8000-000000000012','duplicate_rows',10,100,0.1,false,'not measured'),
  ('a0000000-0000-4000-8000-000000000012','rows_without_scientific',null,90,null,true,null),
  ('a0000000-0000-4000-8000-000000000012','unrecognized_metric',999,999,1,true,null);

select plan(20);

select is((select count(*)::integer
  from public.catalogue_quality_metric_contracts where schema_version=2),
  9,'schema 2 has nine canonical quality keys');

select is((select array_agg(metric_key order by sort_order)
  from public.catalogue_quality_metric_contracts where schema_version=2),
  array['source_rows','kept_rows','duplicate_rows','rows_without_scientific',
    'strength_unparsed','form_unparsed_after_route','form_via_route',
    'price_present','price_null']::text[],
  'schema 2 contract matches the manifest counts');

select ok(not has_table_privilege('anon','public.catalogue_quality_metric_contracts','select')
  and not has_table_privilege('authenticated','public.catalogue_quality_metric_contracts','select')
  and not has_table_privilege('service_role','public.catalogue_quality_metric_contracts','select'),
  'metric contracts are not directly readable by client or worker roles');
select ok(has_function_privilege('service_role',
  'public.portal_dashboard_summary(date,date)','execute'),
  'the existing service-role dashboard access is preserved');

create or replace function pg_temp.phase_k_quality()
returns jsonb language plpgsql as $$
declare v jsonb;
begin
  perform set_config('request.jwt.claims',
    '{"sub":"a0000000-0000-4000-8000-c00000000012","aal":"aal2"}',true);
  set local role authenticated;
  select coalesce(jsonb_agg(jsonb_build_object(
      'key',q.metric_key,'value',q.metric_value,'measured',q.measured,'note',q.note)
      order by q.metric_key),'[]'::jsonb)
    into v
  from public.portal_catalogue_quality('a0000000-0000-4000-8000-000000000012') q;
  reset role;
  return v;
end $$;

create or replace function pg_temp.phase_k_summary()
returns jsonb language plpgsql as $$
declare v jsonb;
begin
  perform set_config('request.jwt.claims',
    '{"sub":"a0000000-0000-4000-8000-000000000012","aal":"aal2"}',true);
  set local role authenticated;
  v := public.portal_dashboard_summary(current_date,current_date);
  reset role;
  return v;
end $$;

select is(jsonb_array_length(pg_temp.phase_k_quality()),9,
  'portal quality returns every expected key, including missing metrics');
select is((select count(*)::integer from jsonb_array_elements(pg_temp.phase_k_quality()) m
  where m->>'measured'='true'),2,
  'only present, measured, non-null metrics count as measured');
select ok((select m->>'measured'='false' and m->>'note'='Not reported for this build'
  from jsonb_array_elements(pg_temp.phase_k_quality()) m where m->>'key'='form_via_route'),
  'a missing expected key is reported as not measured');
select ok((select m->>'measured'='false' and m->>'value' is null
  from jsonb_array_elements(pg_temp.phase_k_quality()) m where m->>'key'='duplicate_rows'),
  'an explicitly unmeasured value does not count as covered');
select ok((select m->>'measured'='false' and m->>'value' is null
  from jsonb_array_elements(pg_temp.phase_k_quality()) m where m->>'key'='rows_without_scientific'),
  'a null-valued metric is not considered measured');
select is((select count(*)::integer from jsonb_array_elements(pg_temp.phase_k_quality()) m
  where m->>'key'='unrecognized_metric'),0,
  'unrecognized optional metrics do not enter the contract response');
select ok((pg_temp.phase_k_summary()->'cards') @>
  '[{"id":"catalogue_latest_build","numerator":2,"denominator":9,"coverage_pct":22.2}]'::jsonb,
  'dashboard coverage uses two measured keys over nine expected keys');
select ok((select card->>'eligible_definition' like '%canonical metric keys%'
  from jsonb_array_elements(pg_temp.phase_k_summary()->'cards') card
  where card->>'id'='catalogue_latest_build'),
  'dashboard explains the canonical metric denominator');
select is((select count(*)::integer from jsonb_array_elements(
    (select card->'details' from jsonb_array_elements(pg_temp.phase_k_summary()->'cards') card
      where card->>'id'='catalogue_latest_build')) d),
  9,'dashboard details contain the schema contract rather than recorded extras');

insert into public.catalogue_builds
  (id,catalog_data_version,schema_version,built_at,row_count,manifest)
values
  ('a0000000-0000-4000-8000-000000000013',909203,3,now(),0,'{}'::jsonb);

select is((select count(*)::integer
  from public.portal_catalogue_quality('a0000000-0000-4000-8000-000000000013')),
  0,'an unsupported schema has no guessed metric contract');
select ok((pg_temp.phase_k_summary()->'cards') @>
  '[{"id":"catalogue_latest_build","numerator":0,"denominator":0,"coverage_pct":null}]'::jsonb,
  'unsupported schema coverage is unavailable, not 0 or 100 percent');
select is((select count(*)::integer
  from public.catalogue_quality_metric_contracts where schema_version=2),
  9,'older schema contracts remain available after a new schema appears');
select is((select count(*)::integer from public.catalogue_quality_metrics
  where build_id='a0000000-0000-4000-8000-000000000012' and metric_key='unrecognized_metric'),
  1,'recording an optional future metric remains allowed');
select ok((select not measured or metric_value is null
  from public.catalogue_quality_metrics
  where build_id='a0000000-0000-4000-8000-000000000012'
    and metric_key='duplicate_rows'),
  'unmeasured source data remains unchanged in storage');
select ok((select measured and metric_value is null
  from public.catalogue_quality_metrics
  where build_id='a0000000-0000-4000-8000-000000000012'
    and metric_key='rows_without_scientific'),
  'the contract layer handles measured flags independently from stored values');
select is((select count(*)::integer from public.catalogue_quality_metric_contracts
  where schema_version=3),0,'new schema versions need an explicit contract before coverage is reported');

select * from finish();
rollback;
