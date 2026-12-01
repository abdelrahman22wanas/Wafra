-- 0028_catalogue_schema.sql
-- Completes the catalogue schema from plan section 3.2.3. 0020 only added
-- catalogue_issues (the triage queue the write functions use); the build,
-- metrics and medicine mirror tables were still missing, so the read layer in
-- 0019 had to approximate catalogue reads against stock data.
--
-- The mirror is public drug data only. It is written by the build/CI pipeline
-- with the service role, never by a portal page, so portal roles get no
-- privileges and RLS is deny-by-default.

-- ============================================================================
-- catalogue_builds: one row per bundled catalog build
-- ============================================================================

create table public.catalogue_builds (
  id                   uuid primary key default gen_random_uuid(),
  catalog_data_version integer not null unique,
  schema_version       integer not null,
  built_at             timestamptz not null,
  source_dataset       text,
  source_license       text,
  row_count            integer,
  db_size_bytes        bigint,
  manifest             jsonb not null default '{}'::jsonb,
  checksum             text,
  created_at           timestamptz not null default now()
);

-- ============================================================================
-- catalogue_quality_metrics: per-build quality metrics
-- ============================================================================

create table public.catalogue_quality_metrics (
  id           uuid primary key default gen_random_uuid(),
  build_id     uuid not null
               references public.catalogue_builds(id) on delete cascade,
  metric_key   text not null,
  metric_value numeric,
  denominator  numeric,
  share        numeric,
  measured     boolean not null default true,
  note         text,
  created_at   timestamptz not null default now(),
  unique (build_id, metric_key)
);

create index catalogue_quality_metrics_build_idx
  on public.catalogue_quality_metrics (build_id);

-- ============================================================================
-- catalogue_medicines: read-only search/validation mirror
-- ============================================================================

create table public.catalogue_medicines (
  build_id         uuid not null
                   references public.catalogue_builds(id) on delete cascade,
  medicine_id      text not null,
  name             text,
  name_ar          text,
  brand            text,
  form             text,
  strength         text,
  pack_size        text,
  route            text,
  price            numeric(12, 2),
  normalized_name  text,
  normalized_brand text,
  ingredient_key   text,
  primary key (build_id, medicine_id)
);

create index catalogue_medicines_name_idx
  on public.catalogue_medicines (normalized_name);
create index catalogue_medicines_brand_idx
  on public.catalogue_medicines (normalized_brand);
create index catalogue_medicines_ingredient_idx
  on public.catalogue_medicines (build_id, ingredient_key);

-- ============================================================================
-- RLS + grants: portal roles read nothing directly; the pipeline uses the
-- service role.
-- ============================================================================

alter table public.catalogue_builds enable row level security;
alter table public.catalogue_quality_metrics enable row level security;
alter table public.catalogue_medicines enable row level security;

revoke all on public.catalogue_builds from public;
revoke all on public.catalogue_builds from anon;
revoke all on public.catalogue_builds from authenticated;
revoke all on public.catalogue_builds from service_role;
grant select, insert, update, delete on public.catalogue_builds to service_role;

revoke all on public.catalogue_quality_metrics from public;
revoke all on public.catalogue_quality_metrics from anon;
revoke all on public.catalogue_quality_metrics from authenticated;
revoke all on public.catalogue_quality_metrics from service_role;
grant select, insert, update, delete on public.catalogue_quality_metrics to service_role;

revoke all on public.catalogue_medicines from public;
revoke all on public.catalogue_medicines from anon;
revoke all on public.catalogue_medicines from authenticated;
revoke all on public.catalogue_medicines from service_role;
grant select, insert, update, delete on public.catalogue_medicines to service_role;
