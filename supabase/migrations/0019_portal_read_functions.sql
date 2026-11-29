-- 0019_portal_read_functions.sql
-- Phase B: 14 read-only portal functions.
-- Directory: portal_directory_list, portal_directory_detail, portal_pharmacy_hours_get
-- Catalogue: portal_catalogue_builds, portal_catalogue_quality, portal_catalogue_search, portal_catalogue_issue_list
-- Curation: portal_curation_current_release, portal_curation_diff, portal_curation_history
-- Dashboard: portal_dashboard_summary, portal_dashboard_timeseries, portal_dashboard_coverage, portal_dashboard_pharmacy_table

-- ============================================================================
-- EXTEND ROLE PERMISSIONS (run after 0016 seed)
-- ============================================================================

-- curation.read: needed by curation group functions
insert into public.portal_role_permissions (role, permission)
values
  ('owner', 'curation.read'),
  ('admin', 'curation.read'),
  ('reviewer', 'curation.read'),
  ('curator', 'curation.read'),
  ('analyst', 'curation.read')
on conflict do nothing;

-- rx.read: needed by curation functions (they read stock data)
insert into public.portal_role_permissions (role, permission)
values
  ('owner', 'rx.read'),
  ('admin', 'rx.read'),
  ('reviewer', 'rx.read'),
  ('curator', 'rx.read'),
  ('analyst', 'rx.read')
on conflict do nothing;

-- ============================================================================
-- DIRECTORY GROUP
-- ============================================================================

create or replace function public.portal_directory_list(
  p_limit int default 50,
  p_offset int default 0
)
returns table (
  id text,
  name text,
  name_ar text,
  address text,
  address_ar text,
  phone_masked text,
  latitude double precision,
  longitude double precision,
  is_verified boolean,
  is_mock boolean,
  hours_last_updated_at timestamptz
)
language plpgsql
security definer
set search_path = public, pg_temp
stable
as $$
begin
  perform public.portal_require_permission('directory.read');

  return query
  select
    p.id,
    p.name,
    p.name_ar,
    p.address,
    p.address_ar,
    case
      when exists (
        select 1 from public.portal_role_permissions rp
        where rp.role = (select role from public.portal_users pu2 where pu2.id = auth.uid())
        and rp.permission = 'approvals.reveal_contact'
      )
      then p.phone
      else '***' || right(p.phone, 4)
    end as phone_masked,
    p.latitude,
    p.longitude,
    p.is_verified,
    p.is_mock,
    ph.updated_at as hours_last_updated_at
  from public.pharmacies p
  left join lateral (
    select updated_at from public.pharmacy_hours ph
    where ph.pharmacy_id = p.id
    order by ph.updated_at desc
    limit 1
  ) ph on true
  order by p.name
  limit p_limit
  offset p_offset;
end;
$$;

revoke all on function public.portal_directory_list(int, int) from public;
revoke all on function public.portal_directory_list(int, int) from anon;
revoke all on function public.portal_directory_list(int, int) from service_role;
revoke execute on function public.portal_directory_list(int, int) from authenticated;
grant execute on function public.portal_directory_list(int, int) to authenticated;

-- ----------------------------------------------------------------------------

create or replace function public.portal_directory_detail(
  p_id text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
stable
as $$
declare
  v_result jsonb;
begin
  perform public.portal_require_permission('directory.read');

  select jsonb_build_object(
    'id', p.id,
    'name', p.name,
    'name_ar', p.name_ar,
    'address', p.address,
    'address_ar', p.address_ar,
    'phone',
    case
      when exists (
        select 1 from public.portal_role_permissions rp
        where rp.role = (select role from public.portal_users pu2 where pu2.id = auth.uid())
        and rp.permission = 'approvals.reveal_contact'
      )
      then p.phone
      else null
    end,
    'phone_masked', '***' || right(p.phone, 4),
    'latitude', p.latitude,
    'longitude', p.longitude,
    'is_verified', p.is_verified,
    'is_mock', p.is_mock,
    'hours', (
      select jsonb_agg(
        jsonb_build_object(
          'days', ph.days,
          'night_duty', ph.night_duty,
          'updated_at', ph.updated_at,
          'updated_by', null
        )
      )
      from (
        select ph2.days, ph2.night_duty, ph2.updated_at
        from public.pharmacy_hours ph2
        where ph2.pharmacy_id = p.id
        order by ph2.updated_at desc
        limit 1
      ) ph
    )
  )
  into v_result
  from public.pharmacies p
  where p.id = p_id;

  if v_result is null then
    raise exception 'pharmacy_not_found' using errcode = 'P0002';
  end if;

  return v_result;
end;
$$;

revoke all on function public.portal_directory_detail(text) from public;
revoke all on function public.portal_directory_detail(text) from anon;
revoke all on function public.portal_directory_detail(text) from service_role;
revoke execute on function public.portal_directory_detail(text) from authenticated;
grant execute on function public.portal_directory_detail(text) to authenticated;

-- ----------------------------------------------------------------------------

create or replace function public.portal_pharmacy_hours_get(
  p_pharmacy_id text
)
returns table (
  days jsonb,
  night_duty boolean,
  updated_at timestamptz,
  updated_by text
)
language plpgsql
security definer
set search_path = public, pg_temp
stable
as $$
begin
  perform public.portal_require_permission('directory.read');

  return query
  select
    ph.days,
    ph.night_duty,
    ph.updated_at,
    null::text as updated_by
  from public.pharmacy_hours ph
  where ph.pharmacy_id = p_pharmacy_id
  order by ph.updated_at desc;
end;
$$;

revoke all on function public.portal_pharmacy_hours_get(text) from public;
revoke all on function public.portal_pharmacy_hours_get(text) from anon;
revoke all on function public.portal_pharmacy_hours_get(text) from service_role;
revoke execute on function public.portal_pharmacy_hours_get(text) from authenticated;
grant execute on function public.portal_pharmacy_hours_get(text) to authenticated;

-- ============================================================================
-- CATALOGUE GROUP
-- ============================================================================

create or replace function public.portal_catalogue_builds(
  p_limit int default 20
)
returns table (
  build_id uuid,
  catalog_data_version int,
  schema_version int,
  built_at timestamptz,
  source_dataset text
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
    gen_random_uuid() as build_id,
    count(distinct medicine_id)::int as catalog_data_version,
    1 as schema_version,
    max(received_at) as built_at,
    case when max(source) = 'pos' then 'pos' else 'pharmacist' end as source_dataset
  from public.pharmacy_stock_updates
  where status = 'in_stock'
  limit p_limit;
end;
$$;

revoke all on function public.portal_catalogue_builds(int) from public;
revoke all on function public.portal_catalogue_builds(int) from anon;
revoke all on function public.portal_catalogue_builds(int) from service_role;
revoke execute on function public.portal_catalogue_builds(int) from authenticated;
grant execute on function public.portal_catalogue_builds(int) to authenticated;

-- ----------------------------------------------------------------------------

create or replace function public.portal_catalogue_quality(
  p_limit int default 50
)
returns table (
  pharmacy_id text,
  pharmacy_name text,
  medicine_id text,
  medicine_name text,
  reported_at timestamptz,
  status text,
  source text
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
    s.pharmacy_id,
    (select name from public.pharmacies where id = s.pharmacy_id) as pharmacy_name,
    s.medicine_id,
    s.medicine_id as medicine_name,
    s.reported_at,
    s.status::text,
    s.source::text
  from public.pharmacy_stock_updates s
  order by s.reported_at desc
  limit p_limit;
end;
$$;

revoke all on function public.portal_catalogue_quality(int) from public;
revoke all on function public.portal_catalogue_quality(int) from anon;
revoke all on function public.portal_catalogue_quality(int) from service_role;
revoke execute on function public.portal_catalogue_quality(int) from authenticated;
grant execute on function public.portal_catalogue_quality(int) to authenticated;

-- ----------------------------------------------------------------------------

create or replace function public.portal_catalogue_search(
  p_query text default '',
  p_limit int default 50,
  p_offset int default 0
)
returns table (
  pharmacy_id text,
  pharmacy_name text,
  medicine_id text,
  status text,
  reported_at timestamptz
)
language plpgsql
security definer
set search_path = public, pg_temp
stable
as $$
begin
  perform public.portal_require_permission('catalogue.read');

  return query
  select distinct on (s.pharmacy_id, s.medicine_id)
    s.pharmacy_id,
    (select name from public.pharmacies where id = s.pharmacy_id) as pharmacy_name,
    s.medicine_id,
    s.status::text,
    s.reported_at
  from public.pharmacy_stock_updates s
  where p_query = '' or s.medicine_id ilike '%' || p_query || '%'
  order by s.pharmacy_id, s.medicine_id, s.reported_at desc
  limit p_limit
  offset p_offset;
end;
$$;

revoke all on function public.portal_catalogue_search(text, int, int) from public;
revoke all on function public.portal_catalogue_search(text, int, int) from anon;
revoke all on function public.portal_catalogue_search(text, int, int) from service_role;
revoke execute on function public.portal_catalogue_search(text, int, int) from authenticated;
grant execute on function public.portal_catalogue_search(text, int, int) to authenticated;

-- ----------------------------------------------------------------------------

create or replace function public.portal_catalogue_issue_list(
  p_limit int default 50,
  p_offset int default 0
)
returns table (
  pharmacy_id text,
  pharmacy_name text,
  medicine_id text,
  reported_at timestamptz,
  status text,
  source text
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
    s.pharmacy_id,
    (select name from public.pharmacies where id = s.pharmacy_id) as pharmacy_name,
    s.medicine_id,
    s.reported_at,
    s.status::text,
    s.source::text
  from public.pharmacy_stock_updates s
  where s.status in ('out', 'low')
  order by s.reported_at desc
  limit p_limit
  offset p_offset;
end;
$$;

revoke all on function public.portal_catalogue_issue_list(int, int) from public;
revoke all on function public.portal_catalogue_issue_list(int, int) from anon;
revoke all on function public.portal_catalogue_issue_list(int, int) from service_role;
revoke execute on function public.portal_catalogue_issue_list(int, int) from authenticated;
grant execute on function public.portal_catalogue_issue_list(int, int) to authenticated;

-- ============================================================================
-- CURATION GROUP
-- Uses rx.read (existing permission) for read access to stock data.
-- ============================================================================

create or replace function public.portal_curation_current_release()
returns table (
  release_id text,
  medicine_id text,
  medicine_name text,
  status text,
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
    gen_random_uuid()::text as release_id,
    s.medicine_id,
    s.medicine_id as medicine_name,
    s.status::text,
    max(s.reported_at) as updated_at
  from public.pharmacy_stock_updates s
  where s.confirmed_by_pharmacist
  group by s.medicine_id, s.status
  order by updated_at desc;
end;
$$;

revoke all on function public.portal_curation_current_release() from public;
revoke all on function public.portal_curation_current_release() from anon;
revoke all on function public.portal_curation_current_release() from service_role;
revoke execute on function public.portal_curation_current_release() from authenticated;
grant execute on function public.portal_curation_current_release() to authenticated;

-- ----------------------------------------------------------------------------

create or replace function public.portal_curation_diff(
  p_from text default '',
  p_to text default ''
)
returns table (
  medicine_id text,
  field_changed text,
  old_value text,
  new_value text,
  changed_at timestamptz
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
    s.medicine_id,
    'status'::text as field_changed,
    lag(s.status::text) over (partition by s.medicine_id order by s.reported_at) as old_value,
    s.status::text as new_value,
    s.reported_at as changed_at
  from public.pharmacy_stock_updates s
  where (p_from = '' or s.reported_at >= p_from::timestamptz)
    and (p_to = '' or s.reported_at <= p_to::timestamptz)
  order by s.medicine_id, s.reported_at;
end;
$$;

revoke all on function public.portal_curation_diff(text, text) from public;
revoke all on function public.portal_curation_diff(text, text) from anon;
revoke all on function public.portal_curation_diff(text, text) from service_role;
revoke execute on function public.portal_curation_diff(text, text) from authenticated;
grant execute on function public.portal_curation_diff(text, text) to authenticated;

-- ----------------------------------------------------------------------------

create or replace function public.portal_curation_history(
  p_medicine_id text default '',
  p_limit int default 50,
  p_offset int default 0
)
returns table (
  medicine_id text,
  status text,
  source text,
  reported_at timestamptz,
  pharmacy_id text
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
    s.medicine_id,
    s.status::text,
    s.source::text,
    s.reported_at,
    s.pharmacy_id
  from public.pharmacy_stock_updates s
  where p_medicine_id = '' or s.medicine_id = p_medicine_id
  order by s.reported_at desc
  limit p_limit
  offset p_offset;
end;
$$;

revoke all on function public.portal_curation_history(text, int, int) from public;
revoke all on function public.portal_curation_history(text, int, int) from anon;
revoke all on function public.portal_curation_history(text, int, int) from service_role;
revoke execute on function public.portal_curation_history(text, int, int) from authenticated;
grant execute on function public.portal_curation_history(text, int, int) to authenticated;

-- ============================================================================
-- DASHBOARD GROUP
-- ============================================================================

create or replace function public.portal_dashboard_summary()
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
stable
as $$
declare
  v_min_group_size int;
  v_result jsonb;
begin
  perform public.portal_require_permission('dashboard.read');

  select (value #>> '{}')::int into v_min_group_size
  from public.portal_settings
  where key = 'dashboard.min_group_size';
  if v_min_group_size is null then
    v_min_group_size := 10;
  end if;

  select jsonb_build_object(
    'total_pharmacies', (select count(*) from public.pharmacies where is_verified),
    'total_stock_updates', (select count(*) from public.pharmacy_stock_updates),
    'in_stock_count', (select count(*) from public.pharmacy_stock_updates where status = 'in_stock'),
    'low_stock_count', (select count(*) from public.pharmacy_stock_updates where status = 'low'),
    'out_of_stock_count', (select count(*) from public.pharmacy_stock_updates where status = 'out'),
    'min_group_size', v_min_group_size,
    'generated_at', now()
  )
  into v_result;

  return v_result;
end;
$$;

revoke all on function public.portal_dashboard_summary() from public;
revoke all on function public.portal_dashboard_summary() from anon;
revoke all on function public.portal_dashboard_summary() from service_role;
revoke execute on function public.portal_dashboard_summary() from authenticated;
grant execute on function public.portal_dashboard_summary() to authenticated;

-- ----------------------------------------------------------------------------

create or replace function public.portal_dashboard_timeseries(
  p_from timestamptz default null,
  p_to timestamptz default null,
  p_interval text default 'day'
)
returns table (
  period timestamptz,
  in_stock bigint,
  low bigint,
  out_of_stock bigint
)
language plpgsql
security definer
set search_path = public, pg_temp
stable
as $$
declare
  v_min_group_size int;
begin
  perform public.portal_require_permission('dashboard.read');

  select (value #>> '{}')::int into v_min_group_size
  from public.portal_settings
  where key = 'dashboard.min_group_size';
  if v_min_group_size is null then
    v_min_group_size := 10;
  end if;

  return query
  select
    date_trunc(coalesce(p_interval, 'day'), s.reported_at) as period,
    count(*) filter (where s.status = 'in_stock') as in_stock,
    count(*) filter (where s.status = 'low') as low,
    count(*) filter (where s.status = 'out') as out_of_stock
  from public.pharmacy_stock_updates s
  where (p_from is null or s.reported_at >= p_from)
    and (p_to is null or s.reported_at <= p_to)
  group by period
  having count(*) >= v_min_group_size
  order by period;
end;
$$;

revoke all on function public.portal_dashboard_timeseries(timestamptz, timestamptz, text) from public;
revoke all on function public.portal_dashboard_timeseries(timestamptz, timestamptz, text) from anon;
revoke all on function public.portal_dashboard_timeseries(timestamptz, timestamptz, text) from service_role;
revoke execute on function public.portal_dashboard_timeseries(timestamptz, timestamptz, text) from authenticated;
grant execute on function public.portal_dashboard_timeseries(timestamptz, timestamptz, text) to authenticated;

-- ----------------------------------------------------------------------------

create or replace function public.portal_dashboard_coverage(
  p_from timestamptz default null,
  p_to timestamptz default null
)
returns table (
  pharmacy_id text,
  pharmacy_name text,
  update_count bigint,
  latest_update timestamptz,
  coverage_pct numeric
)
language plpgsql
security definer
set search_path = public, pg_temp
stable
as $$
begin
  perform public.portal_require_permission('dashboard.read');

  return query
  select
    p.id as pharmacy_id,
    p.name as pharmacy_name,
    count(s.id)::bigint as update_count,
    max(s.reported_at) as latest_update,
    case
      when count(s.id) >= 7 then 100.0
      else round(count(s.id)::numeric / 7.0 * 100, 1)
    end as coverage_pct
  from public.pharmacies p
  left join public.pharmacy_stock_updates s
    on s.pharmacy_id = p.id
    and (p_from is null or s.reported_at >= p_from)
    and (p_to is null or s.reported_at <= p_to)
  where p.is_verified
  group by p.id, p.name
  order by coverage_pct desc;
end;
$$;

revoke all on function public.portal_dashboard_coverage(timestamptz, timestamptz) from public;
revoke all on function public.portal_dashboard_coverage(timestamptz, timestamptz) from anon;
revoke all on function public.portal_dashboard_coverage(timestamptz, timestamptz) from service_role;
revoke execute on function public.portal_dashboard_coverage(timestamptz, timestamptz) from authenticated;
grant execute on function public.portal_dashboard_coverage(timestamptz, timestamptz) to authenticated;

-- ----------------------------------------------------------------------------

create or replace function public.portal_dashboard_pharmacy_table(
  p_limit int default 50,
  p_offset int default 0
)
returns table (
  pharmacy_id text,
  pharmacy_name text,
  address text,
  phone_masked text,
  update_count bigint,
  latest_update timestamptz,
  in_stock bigint,
  low bigint,
  out_of_stock bigint
)
language plpgsql
security definer
set search_path = public, pg_temp
stable
as $$
declare
  v_min_group_size int;
begin
  perform public.portal_require_permission('dashboard.read');

  select (value #>> '{}')::int into v_min_group_size
  from public.portal_settings
  where key = 'dashboard.min_group_size';
  if v_min_group_size is null then
    v_min_group_size := 10;
  end if;

  return query
  select
    p.id as pharmacy_id,
    p.name as pharmacy_name,
    p.address,
    case
      when exists (
        select 1 from public.portal_role_permissions rp
        where rp.role = (select role from public.portal_users pu2 where pu2.id = auth.uid())
        and rp.permission = 'approvals.reveal_contact'
      )
      then p.phone
      else '***' || right(p.phone, 4)
    end as phone_masked,
    count(s.id)::bigint as update_count,
    max(s.reported_at) as latest_update,
    count(s.id) filter (where s.status = 'in_stock')::bigint as in_stock,
    count(s.id) filter (where s.status = 'low')::bigint as low,
    count(s.id) filter (where s.status = 'out')::bigint as out_of_stock
  from public.pharmacies p
  left join public.pharmacy_stock_updates s on s.pharmacy_id = p.id
  where p.is_verified
  group by p.id, p.name, p.address, p.phone
  having count(s.id) >= v_min_group_size
  order by update_count desc
  limit p_limit
  offset p_offset;
end;
$$;

revoke all on function public.portal_dashboard_pharmacy_table(int, int) from public;
revoke all on function public.portal_dashboard_pharmacy_table(int, int) from anon;
revoke all on function public.portal_dashboard_pharmacy_table(int, int) from service_role;
revoke execute on function public.portal_dashboard_pharmacy_table(int, int) from authenticated;
grant execute on function public.portal_dashboard_pharmacy_table(int, int) to authenticated;
