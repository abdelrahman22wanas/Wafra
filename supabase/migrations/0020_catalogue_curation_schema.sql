-- 0020_catalogue_curation_schema.sql
-- Phase C (write side) prerequisite schema.
--
-- Adds the catalogue issue queue and the curation proposal/item/release tables
-- that the Phase C write functions need. The read functions in 0019 already
-- approximate catalogue/curation reads against existing tables; this migration
-- adds the real workflow tables so the write functions have a home.
--
-- All new tables: public schema, RLS enabled, deny-by-default. The portal never
-- grants direct DML to authenticated; every read/write goes through the
-- security-definer functions added in 0021.

-- ============================================================================
-- Enum
-- ============================================================================

create type public.curation_kind as enum ('rx_status', 'equivalence');

create type public.curation_proposal_status as enum
  ('draft', 'submitted', 'approved', 'rejected', 'published', 'withdrawn');

create type public.curation_item_type as enum
  ('rx_set', 'equivalence_exclude', 'equivalence_prefer');

-- ============================================================================
-- catalogue_issues: triage queue for catalog problems
-- ============================================================================

create table public.catalogue_issues (
  id              uuid primary key default gen_random_uuid(),
  build_id        uuid,
  medicine_id     text,
  issue_type      text not null,
  severity        text not null default 'minor'
                  check (severity in ('minor', 'moderate', 'major')),
  status          text not null default 'open'
                  check (status in ('open', 'triaged', 'resolved', 'wont_fix')),
  assigned_to     uuid,
  note            text,
  resolved_in_build_id uuid,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

create index catalogue_issues_triage_idx
  on public.catalogue_issues (status, severity);

alter table public.catalogue_issues enable row level security;
-- deny-by-default; access only through security-definer functions.

revoke all on public.catalogue_issues from public;
revoke all on public.catalogue_issues from anon;
revoke all on public.catalogue_issues from authenticated;
revoke all on public.catalogue_issues from service_role;

-- ============================================================================
-- curation_releases: immutable published bundles
-- ============================================================================

create table public.curation_releases (
  id             uuid primary key default gen_random_uuid(),
  bundle_version integer not null unique check (bundle_version > 0),
  schema_version integer not null default 1,
  payload        jsonb not null,
  payload_text   text not null,
  checksum       text not null,
  published_by   uuid,
  published_at   timestamptz not null default now(),
  notes          text
);

create index curation_releases_version_idx
  on public.curation_releases (bundle_version desc);

alter table public.curation_releases enable row level security;

revoke all on public.curation_releases from public;
revoke all on public.curation_releases from anon;
revoke all on public.curation_releases from authenticated;
revoke all on public.curation_releases from service_role;

-- ============================================================================
-- curation_proposals: draft/review/publish workflow
-- ============================================================================

create table public.curation_proposals (
  id                 uuid primary key default gen_random_uuid(),
  kind               public.curation_kind not null,
  status             public.curation_proposal_status not null default 'draft',
  title              text not null check (char_length(title) between 1 and 200),
  rationale          text,
  base_release_id    uuid references public.curation_releases(id),
  proposed_by        uuid references auth.users(id),
  reviewed_by        uuid,
  published_release_id uuid references public.curation_releases(id),
  review_note        text,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now(),
  -- four-eyes: a reviewer cannot approve their own proposal.
  constraint proposal_four_eyes
    check (proposed_by is null or (reviewed_by is null or proposed_by <> reviewed_by))
);

create index curation_proposals_workflow_idx
  on public.curation_proposals (kind, status, created_at desc);

-- only a reviewer/owner/admin can move a proposal to approved; the four-eyes
-- check above is the hard invariant.

alter table public.curation_proposals enable row level security;

revoke all on public.curation_proposals from public;
revoke all on public.curation_proposals from anon;
revoke all on public.curation_proposals from authenticated;
revoke all on public.curation_proposals from service_role;

-- ============================================================================
-- curation_proposal_items: typed items inside a proposal
-- ============================================================================

create table public.curation_proposal_items (
  id           uuid primary key default gen_random_uuid(),
  proposal_id  uuid not null
              references public.curation_proposals(id) on delete cascade,
  item_type    public.curation_item_type not null,
  match_key    text not null,
  value        jsonb not null,
  rationale    text,
  source_url   text,
  validation   jsonb,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  -- one active item per (proposal, item_type, match_key); edits upsert.
  constraint proposal_item_unique
    unique (proposal_id, item_type, match_key)
);

create index curation_proposal_items_proposal_idx
  on public.curation_proposal_items (proposal_id);

alter table public.curation_proposal_items enable row level security;

revoke all on public.curation_proposal_items from public;
revoke all on public.curation_proposal_items from anon;
revoke all on public.curation_proposal_items from authenticated;
revoke all on public.curation_proposal_items from service_role;
