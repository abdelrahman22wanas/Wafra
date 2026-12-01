-- Phase E: pgTAP tests for curation_bundle + publish payload validation (0024).
--
-- Covers: anon can read the published bundle, up_to_date when the client is
-- current, payload_text present when the client is behind, checksum matches
-- sha256(payload_text), and the publish-time payload validator rejects the
-- four documented rule violations while accepting a valid payload.
--
-- Read-only + pure functions, so this file is idempotent across runs.

\set ON_ERROR_STOP on

select plan(10);

-- ============================================================================
-- Fixture: guarantee at least one published release with a correct checksum,
-- so the bundle assertions hold even when this file runs on its own.
-- ============================================================================

do $$
declare
  v_p text := '{"bundle_version":1,"schema_version":1,"published_at":"2026-01-01T00:00:00Z","rx_overrides":{"version":1,"otc":[],"prescription_only":[]},"equivalence_overrides":{"version":1,"excluded":[],"preferred":[]}}';
begin
  insert into public.curation_releases
    (bundle_version, schema_version, payload, payload_text, checksum,
     published_by, published_at, notes)
  select 1, 1, v_p::jsonb, v_p,
         encode(extensions.digest(v_p::bytea, 'sha256'::text), 'hex'),
         null, '2026-01-01T00:00:00Z'::timestamptz, 'phase e baseline'
  where not exists (select 1 from public.curation_releases);
end;
$$;

-- ============================================================================
-- Helpers
-- ============================================================================

create or replace function pg_temp.pe_anon_call()
returns boolean
language plpgsql as $$
declare v bigint;
begin
  begin
    set local role anon;
    select count(*) into v from public.curation_bundle(0);
    reset role;
    return true;
  exception when others then
    reset role;
    return false;
  end;
end $$;

create or replace function pg_temp.pe_up_to_date()
returns boolean
language plpgsql as $$
declare v boolean;
begin
  reset role;
  select up_to_date into v from public.curation_bundle(2147483647) limit 1;
  return coalesce(v, false);
end $$;

create or replace function pg_temp.pe_payload_behind()
returns boolean
language plpgsql as $$
declare v boolean;
begin
  reset role;
  select (payload_text is not null) into v from public.curation_bundle(0) limit 1;
  return coalesce(v, false);
end $$;

create or replace function pg_temp.pe_checksum_ok()
returns boolean
language plpgsql as $$
declare v_pt text; v_ck text;
begin
  reset role;
  select payload_text, checksum into v_pt, v_ck
    from public.curation_releases
   where payload_text is not null
   order by bundle_version desc limit 1;
  if v_pt is null then return false; end if;
  return encode(extensions.digest(v_pt::bytea, 'sha256'::text), 'hex') = v_ck;
end $$;

create or replace function pg_temp.pe_validate(p_payload jsonb)
returns text
language plpgsql as $$
declare v jsonb;
begin
  reset role;
  v := public.portal_validate_curation_payload(p_payload);
  return v->>'ok';
end $$;

create or replace function pg_temp.pe_validate_item(
  p_kind public.curation_kind,
  p_type public.curation_item_type,
  p_key text,
  p_value jsonb
)
returns text
language plpgsql as $$
declare v jsonb;
begin
  reset role;
  v := public.portal_validate_curation_item(p_kind, p_type, p_key, p_value);
  return v->>'ok';
end $$;

-- ============================================================================
-- curation_bundle
-- ============================================================================

select ok(pg_temp.pe_anon_call(),
  'curation_bundle: anon can read the published bundle');

select ok(pg_temp.pe_up_to_date(),
  'curation_bundle: up_to_date is true when the client is current');

select ok(pg_temp.pe_payload_behind(),
  'curation_bundle: payload_text is returned when the client is behind');

select ok(pg_temp.pe_checksum_ok(),
  'curation_bundle: checksum is sha256(payload_text)');

-- ============================================================================
-- Payload validation (plan section 6.4 step 6)
-- ============================================================================

select is(
  pg_temp.pe_validate('{
    "bundle_version": 2, "schema_version": 1,
    "rx_overrides": {"version": 2, "otc": ["PANADOL"],
                     "prescription_only": ["PANADOL"]},
    "equivalence_overrides": {"version": 2, "excluded": [], "preferred": []}
  }'::jsonb),
  'false',
  'validator rejects a key in both otc and prescription_only');

select is(
  pg_temp.pe_validate('{
    "bundle_version": 2, "schema_version": 1,
    "rx_overrides": {"version": 2, "otc": [], "prescription_only": []},
    "equivalence_overrides": {"version": 2, "excluded": ["ADOL"],
      "preferred": [{"ingredients": ["PARACETAMOL"], "brand": "ADOL"}]}
  }'::jsonb),
  'false',
  'validator rejects a preferred brand that is also excluded');

select is(
  pg_temp.pe_validate('{
    "bundle_version": 2, "schema_version": 1,
    "rx_overrides": {"version": 2, "otc": [], "prescription_only": []},
    "equivalence_overrides": {"version": 2, "excluded": [],
      "preferred": [{"ingredients": [], "brand": "X"}]}
  }'::jsonb),
  'false',
  'validator rejects an empty ingredient set');

select is(
  pg_temp.pe_validate('{
    "bundle_version": 2, "schema_version": 1,
    "rx_overrides": {"version": 2, "otc": ["PANADOL"],
                     "prescription_only": ["AUGMENTIN"]},
    "equivalence_overrides": {"version": 2, "excluded": ["NAN MILK"],
      "preferred": [{"ingredients": ["AMOXICILLIN", "CLAVULANIC ACID"],
                     "brand": "AUGMENTIN"}]}
  }'::jsonb),
  'true',
  'validator accepts a valid payload');

-- ============================================================================
-- Item validation (regression: 0027 fixed an unescaped string that raised
-- 42703 instead of returning ok=false for an rx_set without a status)
-- ============================================================================

select is(
  pg_temp.pe_validate_item('rx_status', 'rx_set', 'PANADOL', '{}'::jsonb),
  'false',
  'item validator: rx_set without status returns ok=false, not a SQL error');

select is(
  pg_temp.pe_validate_item('rx_status', 'rx_set', 'PANADOL',
                           '{"status": "otc"}'::jsonb),
  'true',
  'item validator: rx_set with a valid status passes');
