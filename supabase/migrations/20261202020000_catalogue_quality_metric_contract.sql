-- Versioned catalogue metric keys make quality coverage comparable across builds.
-- A contract row is historical schema, not a row to rewrite when the metrics evolve.

create table public.catalogue_quality_metric_contracts (
  schema_version integer not null check (schema_version > 0),
  metric_key text not null check (length(btrim(metric_key)) > 0),
  display_name text not null check (length(btrim(display_name)) > 0),
  sort_order smallint not null check (sort_order > 0),
  primary key (schema_version, metric_key),
  unique (schema_version, sort_order)
);

alter table public.catalogue_quality_metric_contracts enable row level security;
revoke all on public.catalogue_quality_metric_contracts from public, anon, authenticated, service_role;

comment on table public.catalogue_quality_metric_contracts is
  'Immutable-by-migration expected metric keys, versioned by catalogue manifest schema.';
comment on column public.catalogue_quality_metric_contracts.schema_version is
  'Must match catalogue_builds.schema_version; preserve old contracts for historical builds.';

insert into public.catalogue_quality_metric_contracts
  (schema_version, metric_key, display_name, sort_order)
values
  (2, 'source_rows', 'Source rows', 1),
  (2, 'kept_rows', 'Kept rows', 2),
  (2, 'duplicate_rows', 'Duplicate rows dropped', 3),
  (2, 'rows_without_scientific', 'Rows without scientific name', 4),
  (2, 'strength_unparsed', 'Rows with unparsed strength', 5),
  (2, 'form_unparsed_after_route', 'Rows with unparsed form after route fallback', 6),
  (2, 'form_via_route', 'Rows whose form came from the route column', 7),
  (2, 'price_present', 'Rows with a price', 8),
  (2, 'price_null', 'Rows without a price', 9);

-- Return every expected key, including keys the ingestion pipeline omitted.
-- A missing or null metric is represented as unmeasured, never as zero.
create or replace function public.portal_catalogue_quality(p_build_id uuid)
returns table (
  metric_key text,
  metric_value numeric,
  denominator numeric,
  share numeric,
  measured boolean,
  note text
)
language plpgsql
security definer
set search_path = public, pg_temp
stable
as $$
begin
  perform public.portal_require_permission('catalogue.read');

  return query
  select
    contract.metric_key,
    case when metric.measured and metric.metric_value is not null
      then metric.metric_value else null end,
    metric.denominator,
    metric.share,
    coalesce(metric.measured and metric.metric_value is not null, false),
    case
      when metric.id is null then 'Not reported for this build'
      when not coalesce(metric.measured, false) or metric.metric_value is null
        then coalesce(metric.note, 'Not measured')
      else metric.note
    end
  from public.catalogue_builds build
  join public.catalogue_quality_metric_contracts contract
    on contract.schema_version = build.schema_version
  left join public.catalogue_quality_metrics metric
    on metric.build_id = build.id
   and metric.metric_key = contract.metric_key
  where build.id = p_build_id
  order by contract.sort_order;
end;
$$;

revoke all on function public.portal_catalogue_quality(uuid) from public;
revoke all on function public.portal_catalogue_quality(uuid) from anon;
revoke all on function public.portal_catalogue_quality(uuid) from service_role;
revoke execute on function public.portal_catalogue_quality(uuid) from authenticated;
grant execute on function public.portal_catalogue_quality(uuid) to authenticated;

-- Keep the existing summary calculations and replace only its catalogue quality
-- card with the schema-versioned denominator and expected-key details.
alter function public.portal_dashboard_summary(date, date)
  rename to portal_dashboard_summary_uncontracted;
revoke all on function public.portal_dashboard_summary_uncontracted(date, date)
  from public, anon, authenticated, service_role;

create function public.portal_dashboard_summary(
  p_from date default null,
  p_to date default null
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
stable
as $$
declare
  v_summary jsonb;
  v_cards jsonb;
  v_build public.catalogue_builds;
  v_expected bigint := 0;
  v_measured bigint := 0;
  v_quality jsonb := '[]'::jsonb;
begin
  v_summary := public.portal_dashboard_summary_uncontracted(p_from, p_to);

  select * into v_build
  from public.catalogue_builds
  order by catalog_data_version desc
  limit 1;

  select
    count(*),
    count(*) filter (where metric.measured and metric.metric_value is not null),
    coalesce(jsonb_agg(
      jsonb_build_object(
        'key', contract.metric_key,
        'label', contract.display_name,
        'value', case when metric.measured and metric.metric_value is not null
          then metric.metric_value else null end,
        'denominator', metric.denominator,
        'share', metric.share,
        'measured', coalesce(metric.measured and metric.metric_value is not null, false),
        'note', case
          when metric.id is null then 'Not reported for this build'
          when not coalesce(metric.measured, false) or metric.metric_value is null
            then coalesce(metric.note, 'Not measured')
          else metric.note
        end
      ) order by contract.sort_order
    ), '[]'::jsonb)
  into v_expected, v_measured, v_quality
  from public.catalogue_quality_metric_contracts contract
  left join public.catalogue_quality_metrics metric
    on metric.build_id = v_build.id
   and metric.metric_key = contract.metric_key
  where contract.schema_version = v_build.schema_version;

  select coalesce(jsonb_agg(
    case when card->>'id' = 'catalogue_latest_build' then
      card || jsonb_build_object(
        'numerator', v_measured,
        'denominator', v_expected,
        'coverage_pct', case when v_expected = 0 then null
          else round(v_measured::numeric * 100 / v_expected, 1) end,
        'eligible_definition', 'Measured non-null metric keys / canonical metric keys for the build schema; missing, null, and unmeasured keys count as uncovered; unknown keys are excluded.',
        'details', v_quality
      )
    else card end order by item.ordinality
  ), '[]'::jsonb)
  into v_cards
  from jsonb_array_elements(coalesce(v_summary->'cards', '[]'::jsonb))
    with ordinality as item(card, ordinality);

  return jsonb_set(v_summary, '{cards}', v_cards, true);
end;
$$;

revoke all on function public.portal_dashboard_summary(date, date) from public;
revoke all on function public.portal_dashboard_summary(date, date) from anon;
revoke all on function public.portal_dashboard_summary(date, date) from service_role;
revoke execute on function public.portal_dashboard_summary(date, date) from authenticated;
grant execute on function public.portal_dashboard_summary(date, date) to authenticated;
grant execute on function public.portal_dashboard_summary(date, date) to service_role;
