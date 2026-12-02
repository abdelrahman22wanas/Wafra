-- Replace legacy stock-only dashboard reads with the documented contracts.
-- Patient/install metrics are suppressed at the configured threshold (k >= 10).

drop function if exists public.portal_dashboard_summary();
drop function if exists public.portal_dashboard_summary(date,date);
drop function if exists public.portal_dashboard_timeseries(timestamptz,timestamptz,text);
drop function if exists public.portal_dashboard_timeseries(text,date,date,text);
drop function if exists public.portal_dashboard_coverage(timestamptz,timestamptz);
drop function if exists public.portal_dashboard_coverage();
drop function if exists public.portal_dashboard_pharmacy_table(integer,integer);

create function public.portal_dashboard_summary(p_from date default null,p_to date default null)
returns jsonb language plpgsql security definer
set search_path = public, pg_temp stable as $$
declare
  v_min integer;
  v_from date := coalesce(p_from,current_date-29);
  v_to date := coalesce(p_to,current_date);
  v_now timestamptz := now();
  v_pending bigint;
  v_decided bigint;
  v_stock bigint;
  v_disputes bigint;
  v_alerts bigint;
  v_seen bigint;
  v_actions bigint;
  v_users bigint;
  v_audit bigint;
  v_build public.catalogue_builds;
  v_release public.curation_releases;
  v_proposals bigint;
  v_cards jsonb;
begin
  perform public.portal_require_permission('dashboard.read');
  if v_from > v_to or v_to-v_from > 364 then
    raise exception 'invalid_dashboard_window' using errcode='22023';
  end if;
  select greatest(10,coalesce((value #>> '{}')::integer,10)) into v_min
  from public.portal_settings where key='dashboard.min_group_size';
  v_min := coalesce(v_min,10);
  select count(*) into v_pending from public.pharmacist_verification_requests
    where status in ('pending','needs_info');
  select count(*) into v_decided from public.pharmacist_verification_requests
    where status in ('approved','rejected') and reviewed_at >= v_from
      and reviewed_at < v_to+1;
  select count(*) into v_stock from (
    select pharmacy_id,medicine_id from public.pharmacy_stock_updates
    where reported_at >= v_now-interval '90 days'
    group by pharmacy_id,medicine_id
  ) s;
  select count(*) into v_disputes from public.pharmacy_disputes
    where resolved_at is null and reported_at > v_now-interval '48 hours';
  select count(*) into v_alerts from public.alert_events
    where fired_at >= v_from and fired_at < v_to+1;
  select count(*) into v_seen from public.alert_events
    where seen and fired_at >= v_from and fired_at < v_to+1;
  select count(*) into v_actions from public.portal_audit_log
    where occurred_at >= v_from and occurred_at < v_to+1 and outcome='success';
  select count(distinct actor_id),count(*) into v_users,v_audit
    from public.portal_audit_log where occurred_at >= v_from and occurred_at < v_to+1
    and action <> 'audit.retention_purged';
  select * into v_build from public.catalogue_builds order by catalog_data_version desc limit 1;
  select * into v_release from public.curation_releases order by bundle_version desc limit 1;
  select count(*) into v_proposals from public.curation_proposals
    where status in ('submitted','approved');

  v_cards := jsonb_build_array(
    jsonb_build_object('id','verification_pending','value',v_pending,'numerator',v_pending,
      'denominator',null,'coverage_pct',null,'eligible_definition','Open verification requests',
      'suppressed',false,'suppressed_groups',0,'min_group_size',v_min,'window','current','as_of',v_now,'lag_minutes',0),
    jsonb_build_object('id','verification_decided','value',v_decided,'numerator',v_decided,
      'denominator',v_decided,'coverage_pct',case when v_decided=0 then null else 100 end,
      'eligible_definition','Decisions in the selected window','suppressed',false,'suppressed_groups',0,
      'min_group_size',v_min,'window',jsonb_build_object('from',v_from,'to',v_to),'as_of',v_now,'lag_minutes',0),
    jsonb_build_object('id','stock_active_pairs','value',v_stock,'numerator',v_stock,'denominator',v_stock,
      'coverage_pct',case when v_stock=0 then null else 100 end,
      'eligible_definition','Distinct pharmacy and medicine pairs with a stock update in the last 90 days',
      'suppressed',false,'suppressed_groups',0,'min_group_size',v_min,'window','90 days','as_of',v_now,'lag_minutes',0),
    jsonb_build_object('id','disputes_active','value',case when v_disputes < v_min then null else v_disputes end,
      'numerator',case when v_disputes < v_min then null else v_disputes end,
      'denominator',case when v_disputes < v_min then null else v_disputes end,
      'coverage_pct',case when v_disputes < v_min then null else 100 end,
      'eligible_definition','Active disputes reported in the last 48 hours',
      'suppressed',v_disputes < v_min,'suppressed_groups',case when v_disputes < v_min then 1 else 0 end,
      'min_group_size',v_min,'window','48 hours','as_of',v_now,'lag_minutes',0),
    jsonb_build_object('id','alerts_created','value',case when v_alerts < v_min then null else v_alerts end,
      'numerator',case when v_alerts < v_min then null else v_alerts end,
      'denominator',case when v_alerts < v_min then null else v_alerts end,
      'coverage_pct',case when v_alerts < v_min then null else 100 end,
      'eligible_definition','Alert events in the selected window','suppressed',v_alerts < v_min,
      'suppressed_groups',case when v_alerts < v_min then 1 else 0 end,
      'min_group_size',v_min,'window',jsonb_build_object('from',v_from,'to',v_to),'as_of',v_now,'lag_minutes',0),
    jsonb_build_object('id','alerts_seen','value',case when v_alerts < v_min or v_seen < v_min then null else v_seen end,
      'numerator',case when v_alerts < v_min or v_seen < v_min then null else v_seen end,
      'denominator',case when v_alerts < v_min or v_seen < v_min then null else v_alerts end,
      'coverage_pct',case when v_alerts < v_min or v_seen < v_min then null else round(v_seen::numeric*100/v_alerts,1) end,
      'eligible_definition','Seen alerts / created alerts in the selected window',
      'suppressed',v_alerts < v_min or v_seen < v_min,
      'suppressed_groups',case when v_alerts < v_min or v_seen < v_min then 1 else 0 end,
      'min_group_size',v_min,'window',jsonb_build_object('from',v_from,'to',v_to),'as_of',v_now,'lag_minutes',0),
    jsonb_build_object('id','catalogue_latest_build','value',v_build.catalog_data_version,
      'numerator',v_build.row_count,'denominator',v_build.row_count,'coverage_pct',case when v_build.row_count is null then null else 100 end,
      'eligible_definition','Latest catalogue build row count','suppressed',false,'suppressed_groups',0,
      'min_group_size',v_min,'window','latest build','as_of',v_build.built_at,
      'lag_minutes',case when v_build.built_at is null then null else greatest(0,extract(epoch from(v_now-v_build.built_at))/60)::integer end),
    jsonb_build_object('id','curation_bundle_version','value',v_release.bundle_version,
      'numerator',case when v_release.id is null then 0 else 1 end,'denominator',1,
      'coverage_pct',case when v_release.id is null then 0 else 100 end,
      'eligible_definition','Current published curation bundle','suppressed',false,'suppressed_groups',0,
      'min_group_size',v_min,'window','current','as_of',v_release.published_at,
      'lag_minutes',case when v_release.published_at is null then null else greatest(0,extract(epoch from(v_now-v_release.published_at))/60)::integer end),
    jsonb_build_object('id','curation_pending_proposals','value',v_proposals,'numerator',v_proposals,
      'denominator',v_proposals,'coverage_pct',case when v_proposals=0 then null else 100 end,
      'eligible_definition','Submitted or approved proposals','suppressed',false,'suppressed_groups',0,
      'min_group_size',v_min,'window','current','as_of',v_now,'lag_minutes',0),
    jsonb_build_object('id','portal_actions','value',v_actions,'numerator',v_users,'denominator',v_audit,
      'coverage_pct',case when v_audit=0 then null else round(v_users::numeric*100/v_audit,1) end,
      'eligible_definition','Distinct staff actors / eligible audit rows','suppressed',false,'suppressed_groups',0,
      'min_group_size',v_min,'window',jsonb_build_object('from',v_from,'to',v_to),'as_of',v_now,'lag_minutes',0)
  );
  return jsonb_build_object('cards',v_cards,'total_pharmacies',
    (select count(*) from public.pharmacies where is_verified),
    'generated_at',v_now,'min_group_size',v_min,'window',jsonb_build_object('from',v_from,'to',v_to));
end;
$$;

create function public.portal_dashboard_timeseries(p_metric text,p_from date,p_to date,p_bucket text default 'day')
returns table(bucket_start date,value numeric,numerator numeric,denominator numeric,coverage_pct numeric,suppressed boolean,suppressed_groups integer)
language plpgsql security definer set search_path = public, pg_temp stable as $$
declare v_min integer;
begin
  perform public.portal_require_permission('dashboard.read');
  if p_metric not in ('disputes_active','alerts_created','alerts_seen','portal_actions','verifications_decided','stock_updates')
     or p_bucket <> 'day' or p_from is null or p_to is null or p_from > p_to or p_to-p_from > 364 then
    raise exception 'invalid_dashboard_series' using errcode='22023';
  end if;
  select greatest(10,coalesce((ps.value #>> '{}')::integer,10)) into v_min from public.portal_settings ps where ps.key='dashboard.min_group_size';
  v_min := coalesce(v_min,10);
  return query
  with days as (select d::date as bucket_date from generate_series(p_from::timestamp,p_to::timestamp,interval '1 day') d),
  counts as (
    select d.bucket_date,case p_metric
      when 'disputes_active' then (select count(*) from public.pharmacy_disputes x where x.resolved_at is null and x.reported_at>=d.bucket_date and x.reported_at<d.bucket_date+1)
      when 'alerts_created' then (select count(*) from public.alert_events x where x.fired_at>=d.bucket_date and x.fired_at<d.bucket_date+1)
      when 'alerts_seen' then (select count(*) from public.alert_events x where x.seen and x.fired_at>=d.bucket_date and x.fired_at<d.bucket_date+1)
      when 'portal_actions' then (select count(*) from public.portal_audit_log x where x.outcome='success' and x.occurred_at>=d.bucket_date and x.occurred_at<d.bucket_date+1)
      when 'verifications_decided' then (select count(*) from public.pharmacist_verification_requests x where x.status in ('approved','rejected') and x.reviewed_at>=d.bucket_date and x.reviewed_at<d.bucket_date+1)
      else (select count(*) from public.pharmacy_stock_updates x where x.reported_at>=d.bucket_date and x.reported_at<d.bucket_date+1)
      end::numeric n from days d
  )
  select c.bucket_date,
    case when p_metric in ('disputes_active','alerts_created','alerts_seen') and c.n < v_min then null else c.n end,
    case when p_metric in ('disputes_active','alerts_created','alerts_seen') and c.n < v_min then null else c.n end,
    case when p_metric in ('disputes_active','alerts_created','alerts_seen') and c.n < v_min then null else c.n end,
    case when (p_metric in ('disputes_active','alerts_created','alerts_seen') and c.n < v_min) or c.n=0 then null else 100::numeric end,
    p_metric in ('disputes_active','alerts_created','alerts_seen') and c.n < v_min,
    case when p_metric in ('disputes_active','alerts_created','alerts_seen') and c.n < v_min then 1 else 0 end
  from counts c order by c.bucket_date;
end;
$$;

create function public.portal_dashboard_coverage()
returns table(source text,latest_at timestamptz,row_count bigint,eligible_count bigint,coverage_pct numeric,note text)
language plpgsql security definer set search_path = public, pg_temp stable as $$
begin
  perform public.portal_require_permission('dashboard.read');
  return query
  select 'pharmacies',max(p.updated_at),count(*),count(*) filter(where p.is_verified),
    case when count(*)=0 then null else round(count(*) filter(where p.is_verified)::numeric*100/count(*),1) end,
    'Verified pharmacies / all pharmacies'::text from public.pharmacies p
  union all select 'stock',max(s.received_at),count(*),count(*),100::numeric,'Stock update freshness' from public.pharmacy_stock_updates s
  union all select 'verification',max(r.updated_at),count(*),count(*) filter(where r.status in ('approved','rejected')),
    case when count(*)=0 then null else round(count(*) filter(where r.status in ('approved','rejected'))::numeric*100/count(*),1) end,
    'Decided requests / all verification requests'::text from public.pharmacist_verification_requests r
  union all select 'catalogue',max(b.built_at),count(*),count(*) filter(where b.checksum is not null),
    case when count(*)=0 then null else round(count(*) filter(where b.checksum is not null)::numeric*100/count(*),1) end,
    'Builds with checksum / all builds'::text from public.catalogue_builds b
  union all select 'curation',max(r.published_at),count(*),count(*) filter(where r.checksum is not null),
    case when count(*)=0 then null else round(count(*) filter(where r.checksum is not null)::numeric*100/count(*),1) end,
    'Published bundles with checksum / all releases'::text from public.curation_releases r
  union all select 'portal_activity',max(a.occurred_at),count(*),count(*) filter(where a.actor_id is not null),
    case when count(*)=0 then null else round(count(*) filter(where a.actor_id is not null)::numeric*100/count(*),1) end,
    'Audit entries with staff actor / eligible audit entries'::text from public.portal_audit_log a where a.action<>'audit.retention_purged';
end;
$$;

create function public.portal_dashboard_pharmacy_table(p_limit integer default 50,p_offset integer default 0)
returns table(pharmacy_id text,name text,is_verified boolean,last_stock_at timestamptz,active_pairs integer,hours_complete boolean)
language plpgsql security definer set search_path = public, pg_temp stable as $$
begin
  perform public.portal_require_permission('dashboard.read');
  return query
  select p.id,p.name,p.is_verified,max(s.reported_at),
    count(distinct (s.pharmacy_id,s.medicine_id)) filter(where s.reported_at>=now()-interval '90 days')::integer,
    coalesce(jsonb_array_length(h.days)=7,false)
  from public.pharmacies p left join public.pharmacy_stock_updates s on s.pharmacy_id=p.id
    left join public.pharmacy_hours h on h.pharmacy_id=p.id
  group by p.id,p.name,p.is_verified,h.days order by p.is_verified desc,p.name
  limit least(greatest(coalesce(p_limit,50),1),200) offset greatest(coalesce(p_offset,0),0);
end;
$$;

revoke all on function public.portal_dashboard_summary(date,date) from public,anon,service_role;
revoke all on function public.portal_dashboard_timeseries(text,date,date,text) from public,anon,service_role;
revoke all on function public.portal_dashboard_coverage() from public,anon,service_role;
revoke all on function public.portal_dashboard_pharmacy_table(integer,integer) from public,anon,service_role;
grant execute on function public.portal_dashboard_summary(date,date) to authenticated;
grant execute on function public.portal_dashboard_timeseries(text,date,date,text) to authenticated;
grant execute on function public.portal_dashboard_coverage() to authenticated;
grant execute on function public.portal_dashboard_pharmacy_table(integer,integer) to authenticated;
