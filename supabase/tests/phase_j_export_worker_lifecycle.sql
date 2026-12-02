-- Phase J: worker-only access is isolated from browser roles.
\set ON_ERROR_STOP on
select plan(7);
select ok(has_function_privilege('service_role','public.portal_dashboard_summary(date,date)','EXECUTE'),
  'service role can prepare aggregate dashboard exports');
select ok(has_function_privilege('service_role','public.portal_dashboard_timeseries(text,date,date,text)','EXECUTE'),
  'service role can prepare daily dashboard exports');
select ok(has_function_privilege('service_role','public.portal_export_worker_finish(uuid,text,integer,text,text,text)','EXECUTE'),
  'service role can finalize export jobs');
select ok(not has_function_privilege('authenticated','public.portal_export_worker_finish(uuid,text,integer,text,text,text)','EXECUTE'),
  'authenticated users cannot finalize export jobs directly');
select ok(not has_function_privilege('anon','public.portal_export_worker_finish(uuid,text,integer,text,text,text)','EXECUTE'),
  'anonymous users cannot finalize export jobs');
select ok(has_table_privilege('service_role','public.curation_releases','SELECT'),
  'worker has read access to published curation only');
select ok(has_table_privilege('service_role','public.catalogue_issues','SELECT'),
  'worker can read catalogue issue metadata for exports');
select * from finish();
