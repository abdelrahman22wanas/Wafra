-- 0029_portal_read_repoint.sql
-- Phase B follow-up: repoint four read functions from pharmacy_stock_updates to
-- the workflow tables added in 0020/0028.
--
-- Scope is deliberately narrow. The documented return keys in plan sections
-- 3.3.5/3.3.6 only map cleanly for these four:
--
--   portal_catalogue_builds      -> catalogue_builds
--   portal_catalogue_quality     -> catalogue_quality_metrics
--   portal_catalogue_issue_list  -> catalogue_issues (+ portal_users display name)
--   portal_curation_history      -> curation_proposals (+ releases, portal_users)
--
-- Deferred, still reading pharmacy_stock_updates:
--
--   portal_catalogue_search
--     plan key `scientific_name` has no source column in catalogue_medicines,
--     and `pack_size` is documented as int but the mirror stores text.
--   portal_curation_current_release / portal_curation_diff
--     documented as `returns jsonb`, not the current table shapes.
--
-- Return types change, so each function must be dropped before re-creation:
-- CREATE OR REPLACE cannot change a TABLE return type. Dropping also drops the
-- old grants, so all four re-state their revokes/grants below.

-- ============================================================================
-- CATALOGUE
-- ============================================================================

drop function if exists public.portal_catalogue_builds(int);

create function public.portal_catalogue_builds(
  p_limit int default 20
)
returns table (
  build_id uuid,
  catalog_data_version int,
  schema_version int,
  built_at timestamptz,
  source_dataset text,
  source_license text,
  row_count int,
  db_size_bytes bigint,
  checksum text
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
    b.id,
    b.catalog_data_version,
    b.schema_version,
    b.built_at,
    b.source_dataset,
    b.source_license,
    b.row_count,
    b.db_size_bytes,
    b.checksum
  from public.catalogue_builds b
  order by b.catalog_data_version desc
  limit p_limit;
end;
$$;

revoke all on function public.portal_catalogue_builds(int) from public;
revoke all on function public.portal_catalogue_builds(int) from anon;
revoke all on function public.portal_catalogue_builds(int) from service_role;
revoke execute on function public.portal_catalogue_builds(int) from authenticated;
grant execute on function public.portal_catalogue_builds(int) to authenticated;

-- ----------------------------------------------------------------------------

drop function if exists public.portal_catalogue_quality(int);

create function public.portal_catalogue_quality(
  p_build_id uuid
)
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
    m.metric_key,
    m.metric_value,
    m.denominator,
    m.share,
    m.measured,
    m.note
  from public.catalogue_quality_metrics m
  where m.build_id = p_build_id
  order by m.metric_key;
end;
$$;

revoke all on function public.portal_catalogue_quality(uuid) from public;
revoke all on function public.portal_catalogue_quality(uuid) from anon;
revoke all on function public.portal_catalogue_quality(uuid) from service_role;
revoke execute on function public.portal_catalogue_quality(uuid) from authenticated;
grant execute on function public.portal_catalogue_quality(uuid) to authenticated;

-- ----------------------------------------------------------------------------

drop function if exists public.portal_catalogue_issue_list(int, int);

create function public.portal_catalogue_issue_list(
  p_status text,
  p_issue_type text,
  p_limit int,
  p_offset int
)
returns table (
  issue_id uuid,
  medicine_id text,
  issue_type text,
  severity text,
  status text,
  assigned_to uuid,
  assigned_to_name text,
  note text,
  created_at timestamptz,
  updated_at timestamptz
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
    i.id,
    i.medicine_id,
    i.issue_type,
    i.severity,
    i.status,
    i.assigned_to,
    u.display_name,
    i.note,
    i.created_at,
    i.updated_at
  from public.catalogue_issues i
  left join public.portal_users u on u.id = i.assigned_to
  where (p_status is null or p_status = '' or i.status = p_status)
    and (p_issue_type is null or p_issue_type = ''
         or i.issue_type = p_issue_type)
  order by i.created_at desc
  limit p_limit
  offset p_offset;
end;
$$;

revoke all on function public.portal_catalogue_issue_list(text, text, int, int) from public;
revoke all on function public.portal_catalogue_issue_list(text, text, int, int) from anon;
revoke all on function public.portal_catalogue_issue_list(text, text, int, int) from service_role;
revoke execute on function public.portal_catalogue_issue_list(text, text, int, int) from authenticated;
grant execute on function public.portal_catalogue_issue_list(text, text, int, int) to authenticated;

-- ============================================================================
-- CURATION
-- ============================================================================

drop function if exists public.portal_curation_history(text, int, int);

create function public.portal_curation_history(
  p_kind text,
  p_limit int,
  p_offset int
)
returns table (
  proposal_id uuid,
  title text,
  status text,
  proposed_by uuid,
  proposed_by_name text,
  reviewed_by uuid,
  reviewed_by_name text,
  bundle_version int,
  created_at timestamptz,
  updated_at timestamptz
)
language plpgsql
security definer
set search_path = public, pg_temp
stable
as $$
begin
  perform public.portal_require_permission('rx.read');

  return query
  select
    p.id,
    p.title,
    p.status::text,
    p.proposed_by,
    pu.display_name,
    p.reviewed_by,
    ru.display_name,
    r.bundle_version,
    p.created_at,
    p.updated_at
  from public.curation_proposals p
  left join public.portal_users pu on pu.id = p.proposed_by
  left join public.portal_users ru on ru.id = p.reviewed_by
  left join public.curation_releases r on r.id = p.published_release_id
  where p_kind is null or p_kind = '' or p.kind::text = p_kind
  order by p.created_at desc
  limit p_limit
  offset p_offset;
end;
$$;

revoke all on function public.portal_curation_history(text, int, int) from public;
revoke all on function public.portal_curation_history(text, int, int) from anon;
revoke all on function public.portal_curation_history(text, int, int) from service_role;
revoke execute on function public.portal_curation_history(text, int, int) from authenticated;
grant execute on function public.portal_curation_history(text, int, int) to authenticated;
