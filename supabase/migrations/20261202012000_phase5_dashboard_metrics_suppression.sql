-- Complete the Phase 5 metric set from WEB_PORTAL_PLAN.md §7.4 and enforce
-- complementary suppression for patient-derived dispute and alert metrics.

create or replace function public.portal_dashboard_summary(p_from date default null,p_to date default null)
returns jsonb language plpgsql security definer
set search_path = public, pg_temp stable as $$
declare
  v_min integer;
  v_from date := coalesce(p_from,current_date-29);
  v_to date := coalesce(p_to,current_date);
  v_now timestamptz := now();
  v_pending bigint;
  v_decided bigint;
  v_decided_eligible bigint;
  v_median_hours numeric;
  v_stock90 bigint;
  v_stock365 bigint;
  v_age_0_24 bigint;
  v_age_24_48 bigint;
  v_age_over48 bigint;
  v_disputes bigint;
  v_disputes_matched bigint;
  v_disputes_suppressed integer := 0;
  v_dispute_day_hidden integer := 0;
  v_dispute_reasons jsonb;
  v_alerts bigint;
  v_seen bigint;
  v_push bigint;
  v_alert_hidden integer := 0;
  v_actions bigint;
  v_users bigint;
  v_audit bigint;
  v_build public.catalogue_builds;
  v_release public.curation_releases;
  v_proposals bigint;
  v_quality jsonb;
  v_quality_measured bigint;
  v_quality_total bigint;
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
  select count(*),count(*) filter(where submitted_at is not null and reviewed_at is not null),
    percentile_cont(0.5) within group(order by extract(epoch from(reviewed_at-submitted_at))/3600)
      filter(where submitted_at is not null and reviewed_at is not null)
    into v_decided,v_decided_eligible,v_median_hours
    from public.pharmacist_verification_requests
    where status in ('approved','rejected') and reviewed_at >= v_from and reviewed_at < v_to+1;

  with latest as (
    select distinct on(pharmacy_id,medicine_id) pharmacy_id,medicine_id,reported_at
      from public.pharmacy_stock_updates order by pharmacy_id,medicine_id,reported_at desc,received_at desc
  )
  select count(*) filter(where reported_at >= v_now-interval '90 days'),
    count(*) filter(where reported_at >= v_now-interval '365 days'),
    count(*) filter(where reported_at >= v_now-interval '24 hours'),
    count(*) filter(where reported_at < v_now-interval '24 hours' and reported_at >= v_now-interval '48 hours'),
    count(*) filter(where reported_at < v_now-interval '48 hours' and reported_at >= v_now-interval '90 days')
    into v_stock90,v_stock365,v_age_0_24,v_age_24_48,v_age_over48 from latest;

  select count(*) into v_disputes from public.pharmacy_disputes
    where resolved_at is null and reported_at > v_now-interval '48 hours';
  select count(*) into v_disputes_matched from public.pharmacy_disputes d
    where d.resolved_at is null and d.reported_at > v_now-interval '48 hours'
      and exists(select 1 from public.pharmacy_stock_updates s
        where s.pharmacy_id=d.pharmacy_id and s.medicine_id=d.medicine_id
          and s.reported_at >= v_now-interval '90 days');
  with day_counts as (
    select d::date as bucket_date,count(x.id) n from generate_series(v_from::timestamp,v_to::timestamp,interval '1 day') d
    left join public.pharmacy_disputes x on x.reported_at>=d::date and x.reported_at<d::date+1
      and x.resolved_at is null group by d::date
  ) select count(*) filter(where n<v_min)::integer into v_dispute_day_hidden from day_counts;
  select coalesce(jsonb_agg(jsonb_build_object('reason',r.reason,'value',
      case when r.n between 1 and v_min-1 then null else r.n end,
      'suppressed',r.n between 1 and v_min-1) order by r.reason),'[]'::jsonb),
    count(*) filter(where r.n between 1 and v_min-1)::integer
    into v_dispute_reasons,v_disputes_suppressed
    from (select reason::text reason,count(*) n from public.pharmacy_disputes
      where resolved_at is null and reported_at > v_now-interval '48 hours' group by reason) r;
  v_disputes_suppressed := v_disputes_suppressed+v_dispute_day_hidden;
  if v_disputes < v_min then v_disputes_suppressed := v_disputes_suppressed+1; end if;
  -- A visible total plus hidden reason cells can reveal their exact values.
  if v_disputes_suppressed > 0 then
    v_dispute_reasons := (select coalesce(jsonb_agg(jsonb_build_object('reason',x->>'reason',
      'value',null,'suppressed',true)),'[]'::jsonb) from jsonb_array_elements(v_dispute_reasons) x);
  end if;

  select count(*),count(*) filter(where seen),
    count(*) filter(where exists(select 1 from public.push_tokens t where t.user_id=e.user_id))
    into v_alerts,v_seen,v_push from public.alert_events e
    where fired_at >= v_from and fired_at < v_to+1;
  with daily as (
    select d::date as bucket_date,count(e.id) created,count(e.id) filter(where e.seen) seen,
      count(e.id) filter(where exists(select 1 from public.push_tokens t where t.user_id=e.user_id)) push
    from generate_series(v_from::timestamp,v_to::timestamp,interval '1 day') d
    left join public.alert_events e on e.fired_at>=d::date and e.fired_at<d::date+1 group by d::date
  ) select count(*) filter(where created<v_min or seen between 1 and v_min-1 or created-seen between 1 and v_min-1 or push between 1 and v_min-1 or created-push between 1 and v_min-1)::integer
    into v_alert_hidden from daily;
  select count(*) into v_actions from public.portal_audit_log
    where occurred_at >= v_from and occurred_at < v_to+1 and outcome='success';
  select count(distinct actor_id),count(*) into v_users,v_audit from public.portal_audit_log
    where occurred_at >= v_from and occurred_at < v_to+1 and action<>'audit.retention_purged';
  select * into v_build from public.catalogue_builds order by catalog_data_version desc limit 1;
  select * into v_release from public.curation_releases order by bundle_version desc limit 1;
  select count(*) into v_proposals from public.curation_proposals where status in ('submitted','approved');
  select count(*),count(*) filter(where measured),coalesce(jsonb_agg(jsonb_build_object(
    'key',metric_key,'value',case when measured then metric_value else null end,'denominator',denominator,'share',share,'measured',measured)
    order by metric_key),'[]'::jsonb)
    into v_quality_total,v_quality_measured,v_quality
    from public.catalogue_quality_metrics where build_id=v_build.id;

  v_cards := jsonb_build_array(
    jsonb_build_object('id','verification_pending','value',v_pending,'numerator',v_pending,'denominator',null,'coverage_pct',null,'eligible_definition','Open verification requests','suppressed',false,'suppressed_groups',0,'min_group_size',v_min,'window','current','as_of',v_now,'lag_minutes',0),
    jsonb_build_object('id','verification_decided','value',v_decided,'numerator',v_decided_eligible,'denominator',v_decided,'coverage_pct',case when v_decided=0 then null else round(v_decided_eligible::numeric*100/v_decided,1) end,'eligible_definition','Decided requests with submitted_at and reviewed_at / all decisions in the selected window','suppressed',false,'suppressed_groups',0,'min_group_size',v_min,'window',jsonb_build_object('from',v_from,'to',v_to),'as_of',v_now,'lag_minutes',0),
    jsonb_build_object('id','verification_median_hours','value',round(v_median_hours,2),'numerator',v_decided_eligible,'denominator',v_decided,'coverage_pct',case when v_decided=0 then null else round(v_decided_eligible::numeric*100/v_decided,1) end,'eligible_definition','Median hours from submission to decision, only where both timestamps exist','suppressed',false,'suppressed_groups',0,'min_group_size',v_min,'window',jsonb_build_object('from',v_from,'to',v_to),'as_of',v_now,'lag_minutes',0),
    jsonb_build_object('id','stock_active_pairs','value',v_stock90,'numerator',v_stock90,'denominator',v_stock365,'coverage_pct',case when v_stock365=0 then null else round(v_stock90::numeric*100/v_stock365,1) end,'eligible_definition','Distinct pharmacy-medicine pairs last updated in 90 days / pairs last updated in 365 days','suppressed',false,'suppressed_groups',0,'min_group_size',v_min,'window','90 / 365 days','as_of',v_now,'lag_minutes',0,'details',jsonb_build_array(jsonb_build_object('label','0–24 hours','value',v_age_0_24),jsonb_build_object('label','24–48 hours','value',v_age_24_48),jsonb_build_object('label','48 hours–90 days','value',v_age_over48))),
    jsonb_build_object('id','disputes_active','value',case when v_disputes_suppressed>0 then null else v_disputes end,'numerator',case when v_disputes_suppressed>0 then null else v_disputes end,'denominator',case when v_disputes_suppressed>0 then null else v_disputes end,'coverage_pct',case when v_disputes_suppressed>0 then null else 100 end,'eligible_definition','Active disputes reported in the last 48 hours','suppressed',v_disputes_suppressed>0,'suppressed_groups',v_disputes_suppressed,'min_group_size',v_min,'window','48 hours','as_of',v_now,'lag_minutes',0),
    jsonb_build_object('id','disputes_rate','value',case when v_disputes_suppressed>0 or v_stock90=0 then null else round(v_disputes::numeric*100/v_stock90,2) end,'numerator',case when v_disputes_suppressed>0 or v_stock90=0 then null else v_disputes end,'denominator',case when v_disputes_suppressed>0 or v_stock90=0 then null else v_stock90 end,'coverage_pct',case when v_disputes_suppressed>0 or v_stock90=0 then null else round(v_disputes::numeric*100/v_stock90,2) end,'eligible_definition','Active disputes / active stock pairs × 100','suppressed',v_disputes_suppressed>0 or v_stock90=0,'suppressed_groups',case when v_disputes_suppressed>0 then v_disputes_suppressed else 0 end,'min_group_size',v_min,'window','48 hours / 90 days','as_of',v_now,'lag_minutes',0),
    jsonb_build_object('id','disputes_pair_coverage','value',case when v_disputes_suppressed>0 or v_disputes_matched between 1 and v_min-1 or v_disputes-v_disputes_matched between 1 and v_min-1 then null else v_disputes_matched end,'numerator',case when v_disputes_suppressed>0 or v_disputes_matched between 1 and v_min-1 or v_disputes-v_disputes_matched between 1 and v_min-1 then null else v_disputes_matched end,'denominator',case when v_disputes_suppressed>0 or v_disputes_matched between 1 and v_min-1 or v_disputes-v_disputes_matched between 1 and v_min-1 then null else v_disputes end,'coverage_pct',case when v_disputes_suppressed>0 or v_disputes_matched between 1 and v_min-1 or v_disputes-v_disputes_matched between 1 and v_min-1 then null when v_disputes=0 then null else round(v_disputes_matched::numeric*100/v_disputes,1) end,'eligible_definition','Active disputes with a matching stock pair updated in the last 90 days / active disputes','suppressed',v_disputes_suppressed>0 or v_disputes_matched between 1 and v_min-1 or v_disputes-v_disputes_matched between 1 and v_min-1 or v_disputes=0,'suppressed_groups',v_disputes_suppressed+case when v_disputes_matched between 1 and v_min-1 or v_disputes-v_disputes_matched between 1 and v_min-1 then 1 else 0 end,'min_group_size',v_min,'window','48 hours / 90 days','as_of',v_now,'lag_minutes',0),
    jsonb_build_object('id','disputes_by_reason','value',case when v_disputes_suppressed>0 then null else v_disputes end,'numerator',case when v_disputes_suppressed>0 then null else v_disputes end,'denominator',case when v_disputes_suppressed>0 then null else v_disputes end,'coverage_pct',case when v_disputes_suppressed>0 or v_disputes=0 then null else 100 end,'eligible_definition','Active disputes grouped by reason; all groups and total are suppressed together when any reason has fewer than the threshold','suppressed',v_disputes_suppressed>0,'suppressed_groups',v_disputes_suppressed,'min_group_size',v_min,'window','48 hours','as_of',v_now,'lag_minutes',0,'details',case when v_disputes_suppressed>0 then '[]'::jsonb else v_dispute_reasons end),
    jsonb_build_object('id','alerts_created','value',case when v_alerts<v_min or v_alert_hidden>0 then null else v_alerts end,'numerator',case when v_alerts<v_min or v_alert_hidden>0 then null else v_alerts end,'denominator',case when v_alerts<v_min or v_alert_hidden>0 then null else v_alerts end,'coverage_pct',case when v_alerts<v_min or v_alert_hidden>0 then null else 100 end,'eligible_definition','Alert events in the selected window; aggregate is suppressed when a daily or complementary cell could be reconstructed','suppressed',v_alerts<v_min or v_alert_hidden>0,'suppressed_groups',v_alert_hidden+case when v_alerts<v_min then 1 else 0 end,'min_group_size',v_min,'window',jsonb_build_object('from',v_from,'to',v_to),'as_of',v_now,'lag_minutes',0),
    jsonb_build_object('id','alerts_seen','value',case when v_alerts<v_min or v_seen between 1 and v_min-1 or v_alerts-v_seen between 1 and v_min-1 or v_alert_hidden>0 then null else v_seen end,'numerator',case when v_alerts<v_min or v_seen between 1 and v_min-1 or v_alerts-v_seen between 1 and v_min-1 or v_alert_hidden>0 then null else v_seen end,'denominator',case when v_alerts<v_min or v_seen between 1 and v_min-1 or v_alerts-v_seen between 1 and v_min-1 or v_alert_hidden>0 then null else v_alerts end,'coverage_pct',case when v_alerts<v_min or v_seen between 1 and v_min-1 or v_alerts-v_seen between 1 and v_min-1 or v_alert_hidden>0 then null else round(v_seen::numeric*100/nullif(v_alerts,0),1) end,'eligible_definition','Seen alerts / created alerts; complementary and daily cells use the same suppression threshold','suppressed',v_alerts<v_min or v_seen between 1 and v_min-1 or v_alerts-v_seen between 1 and v_min-1 or v_alert_hidden>0,'suppressed_groups',v_alert_hidden+case when v_alerts<v_min or v_seen between 1 and v_min-1 or v_alerts-v_seen between 1 and v_min-1 then 1 else 0 end,'min_group_size',v_min,'window',jsonb_build_object('from',v_from,'to',v_to),'as_of',v_now,'lag_minutes',0),
    jsonb_build_object('id','alerts_push_coverage','value',case when v_alerts<v_min or v_push between 1 and v_min-1 or v_alerts-v_push between 1 and v_min-1 or v_alert_hidden>0 then null else v_push end,'numerator',case when v_alerts<v_min or v_push between 1 and v_min-1 or v_alerts-v_push between 1 and v_min-1 or v_alert_hidden>0 then null else v_push end,'denominator',case when v_alerts<v_min or v_push between 1 and v_min-1 or v_alerts-v_push between 1 and v_min-1 or v_alert_hidden>0 then null else v_alerts end,'coverage_pct',case when v_alerts<v_min or v_push between 1 and v_min-1 or v_alerts-v_push between 1 and v_min-1 or v_alert_hidden>0 then null else round(v_push::numeric*100/nullif(v_alerts,0),1) end,'eligible_definition','Alert events for users with a current push token / alert events (approximate; token presence is not delivery confirmation); both outcomes must meet k','suppressed',v_alerts<v_min or v_push between 1 and v_min-1 or v_alerts-v_push between 1 and v_min-1 or v_alert_hidden>0,'suppressed_groups',v_alert_hidden+case when v_alerts<v_min or v_push between 1 and v_min-1 or v_alerts-v_push between 1 and v_min-1 then 1 else 0 end,'min_group_size',v_min,'window',jsonb_build_object('from',v_from,'to',v_to),'as_of',v_now,'lag_minutes',0),
    jsonb_build_object('id','catalogue_latest_build','value',v_build.catalog_data_version,'numerator',v_quality_measured,'denominator',v_quality_total,'coverage_pct',case when v_quality_total=0 then null else round(v_quality_measured::numeric*100/v_quality_total,1) end,'eligible_definition','Measured catalogue quality metrics / recorded quality metrics for latest build','suppressed',false,'suppressed_groups',0,'min_group_size',v_min,'window','latest build','as_of',v_build.built_at,'lag_minutes',case when v_build.built_at is null then null else greatest(0,extract(epoch from(v_now-v_build.built_at))/60)::integer end,'details',v_quality),
    jsonb_build_object('id','curation_bundle_version','value',v_release.bundle_version,'numerator',case when v_release.id is null then 0 else 1 end,'denominator',1,'coverage_pct',case when v_release.id is null then null else 100 end,'eligible_definition','Current published curation bundle','suppressed',false,'suppressed_groups',0,'min_group_size',v_min,'window','current','as_of',v_release.published_at,'lag_minutes',case when v_release.published_at is null then null else greatest(0,extract(epoch from(v_now-v_release.published_at))/60)::integer end,'age_days',case when v_release.published_at is null then null else floor(extract(epoch from(v_now-v_release.published_at))/86400)::integer end),
    jsonb_build_object('id','curation_release_checksums','value',(select count(*) from public.curation_releases where checksum is not null),'numerator',(select count(*) from public.curation_releases where checksum is not null),'denominator',(select count(*) from public.curation_releases),'coverage_pct',case when not exists(select 1 from public.curation_releases) then null else round((select count(*) filter(where checksum is not null)::numeric*100/nullif(count(*),0) from public.curation_releases),1) end,'eligible_definition','Releases with checksum / all published releases','suppressed',false,'suppressed_groups',0,'min_group_size',v_min,'window','all releases','as_of',v_now,'lag_minutes',0),
    jsonb_build_object('id','curation_pending_proposals','value',v_proposals,'numerator',v_proposals,'denominator',v_proposals,'coverage_pct',case when v_proposals=0 then null else 100 end,'eligible_definition','Submitted or approved proposals','suppressed',false,'suppressed_groups',0,'min_group_size',v_min,'window','current','as_of',v_now,'lag_minutes',0),
    jsonb_build_object('id','portal_actions','value',v_actions,'numerator',v_users,'denominator',v_audit,'coverage_pct',case when v_audit=0 then null else round(v_users::numeric*100/v_audit,1) end,'eligible_definition','Distinct staff actors / eligible audit rows; successful action count is the card value','suppressed',false,'suppressed_groups',0,'min_group_size',v_min,'window',jsonb_build_object('from',v_from,'to',v_to),'as_of',v_now,'lag_minutes',0)
  );
  return jsonb_build_object('cards',v_cards,'total_pharmacies',(select count(*) from public.pharmacies where is_verified),'generated_at',v_now,'min_group_size',v_min,'window',jsonb_build_object('from',v_from,'to',v_to));
end;
$$;

revoke all on function public.portal_dashboard_summary(date,date) from public,anon;
grant execute on function public.portal_dashboard_summary(date,date) to authenticated;
grant execute on function public.portal_dashboard_summary(date,date) to service_role;

create or replace function public.portal_dashboard_timeseries(p_metric text,p_from date,p_to date,p_bucket text default 'day')
returns table(bucket_start date,value numeric,numerator numeric,denominator numeric,coverage_pct numeric,suppressed boolean,suppressed_groups integer)
language plpgsql security definer set search_path = public, pg_temp stable as $$
declare v_min integer;
begin
  perform public.portal_require_permission('dashboard.read');
  if p_metric not in ('disputes_active','alerts_created','alerts_seen','portal_actions','verifications_decided','stock_updates')
     or p_bucket <> 'day' or p_from is null or p_to is null or p_from > p_to or p_to-p_from > 364 then
    raise exception 'invalid_dashboard_series' using errcode='22023';
  end if;
  select greatest(10,coalesce((ps.value #>> '{}')::integer,10)) into v_min
    from public.portal_settings ps where ps.key='dashboard.min_group_size';
  v_min := coalesce(v_min,10);
  return query
  with days as (select d::date bucket_date from generate_series(p_from::timestamp,p_to::timestamp,interval '1 day') d),
  counts as (
    select d.bucket_date,
      case p_metric
        when 'disputes_active' then (select count(*) from public.pharmacy_disputes x where x.resolved_at is null and x.reported_at>=d.bucket_date and x.reported_at<d.bucket_date+1)
        when 'alerts_created' then (select count(*) from public.alert_events x where x.fired_at>=d.bucket_date and x.fired_at<d.bucket_date+1)
        when 'alerts_seen' then (select count(*) from public.alert_events x where x.seen and x.fired_at>=d.bucket_date and x.fired_at<d.bucket_date+1)
        when 'portal_actions' then (select count(*) from public.portal_audit_log x where x.outcome='success' and x.occurred_at>=d.bucket_date and x.occurred_at<d.bucket_date+1)
        when 'verifications_decided' then (select count(*) from public.pharmacist_verification_requests x where x.status in ('approved','rejected') and x.reviewed_at>=d.bucket_date and x.reviewed_at<d.bucket_date+1)
        else (select count(*) from public.pharmacy_stock_updates x where x.reported_at>=d.bucket_date and x.reported_at<d.bucket_date+1)
      end::numeric n,
      case when p_metric='alerts_seen' then (select count(*) from public.alert_events x where x.fired_at>=d.bucket_date and x.fired_at<d.bucket_date+1)::numeric else null::numeric end d
    from days d
  ), protected as (
    select c.*,((p_metric in ('disputes_active','alerts_created') and c.n<v_min) or
      (p_metric='alerts_seen' and (c.d<v_min or c.n between 1 and v_min-1 or c.d-c.n between 1 and v_min-1))) hide from counts c
  )
  select c.bucket_date,case when c.hide then null else c.n end,case when c.hide then null else c.n end,
    case when c.hide then null else coalesce(c.d,c.n) end,
    case when c.hide then null when p_metric='alerts_seen' then round(c.n*100/nullif(c.d,0),1) when c.n=0 then null else 100::numeric end,
    c.hide,case when c.hide then 1 else 0 end
  from protected c order by c.bucket_date;
end;
$$;
revoke all on function public.portal_dashboard_timeseries(text,date,date,text) from public,anon;
grant execute on function public.portal_dashboard_timeseries(text,date,date,text) to authenticated;
grant execute on function public.portal_dashboard_timeseries(text,date,date,text) to service_role;
