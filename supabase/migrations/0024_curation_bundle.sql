-- 0024_curation_bundle.sql
-- Phase E: the mobile-app-facing curation bundle read + full publish validation.
--
-- curation_bundle(p_client_version) is the ONLY function granted to anon
-- (plan section 3.5). It exposes only published release rows: no personal
-- data, no drafts, no proposals.
--
-- portal_validate_curation_payload(...) implements the publish-time payload
-- rules from plan section 6.4 step 6. portal_curation_publish is redefined to
-- stamp the correct in-payload versions, include published_at, and refuse to
-- insert a payload that fails validation.

-- ============================================================================
-- curation_bundle: latest published release, or up_to_date when the client
-- already has it. Granted to anon + authenticated.
-- ============================================================================

create or replace function public.curation_bundle(
  p_client_version int default 0
)
returns table (
  bundle_version int,
  schema_version int,
  payload_text   text,
  checksum       text,
  published_at   timestamptz,
  up_to_date     boolean
)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
  v_rel public.curation_releases;
begin
  select * into v_rel from public.curation_releases
   order by bundle_version desc
   limit 1;

  if v_rel is null then
    -- nothing published yet: the app keeps its bundled assets.
    return query select null::int, null::int, null::text, null::text,
                        null::timestamptz, true;
    return;
  end if;

  if coalesce(p_client_version, 0) >= v_rel.bundle_version then
    return query select v_rel.bundle_version, v_rel.schema_version,
                        null::text, v_rel.checksum, v_rel.published_at, true;
  end if;

  return query select v_rel.bundle_version, v_rel.schema_version,
                      v_rel.payload_text, v_rel.checksum, v_rel.published_at, false;
end;
$$;

revoke all on function public.curation_bundle(int) from public;
revoke all on function public.curation_bundle(int) from service_role;
grant execute on function public.curation_bundle(int) to anon;
grant execute on function public.curation_bundle(int) to authenticated;

-- ============================================================================
-- portal_validate_curation_payload: publish-time payload validation
-- (plan section 6.4 step 6). Returns {ok: bool, errors: [text]}.
-- ============================================================================

create or replace function public.portal_validate_curation_payload(
  p_payload jsonb
)
returns jsonb
language plpgsql
immutable
security definer
set search_path = public
as $$
declare
  v_errors text[] := '{}';
  v_otc text[];
  v_rx text[];
  v_excluded text[];
  v_bad text[];
  v_item jsonb;
  v_brand text;
  v_ings jsonb;
begin
  if p_payload is null or jsonb_typeof(p_payload) <> 'object' then
    return jsonb_build_object('ok', false,
      'errors', '["payload must be a JSON object"]'::jsonb);
  end if;

  if coalesce(p_payload->>'schema_version', '') <> '1' then
    v_errors := array_append(v_errors, 'schema_version must be 1');
  end if;

  -- rx_overrides.otc / prescription_only must be arrays of strings.
  if jsonb_typeof(p_payload->'rx_overrides'->'otc') is distinct from 'array' then
    v_errors := array_append(v_errors, 'rx_overrides.otc must be an array');
    v_otc := '{}';
  else
    select coalesce(array_agg(upper(x)), '{}') into v_otc
      from jsonb_array_elements_text(p_payload->'rx_overrides'->'otc') x;
  end if;

  if jsonb_typeof(p_payload->'rx_overrides'->'prescription_only') is distinct from 'array' then
    v_errors := array_append(v_errors, 'rx_overrides.prescription_only must be an array');
    v_rx := '{}';
  else
    select coalesce(array_agg(upper(x)), '{}') into v_rx
      from jsonb_array_elements_text(p_payload->'rx_overrides'->'prescription_only') x;
  end if;

  -- duplicates within each list.
  select array_agg(x) into v_bad from (
    select unnest(v_otc) as x group by 1 having count(*) > 1
  ) d;
  if v_bad is not null then
    v_errors := array_append(v_errors, 'duplicate otc keys: ' || array_to_string(v_bad, ','));
  end if;
  select array_agg(x) into v_bad from (
    select unnest(v_rx) as x group by 1 having count(*) > 1
  ) d;
  if v_bad is not null then
    v_errors := array_append(v_errors, 'duplicate prescription_only keys: ' || array_to_string(v_bad, ','));
  end if;

  -- a key may not be in both lists.
  select array_agg(x) into v_bad from (
    select unnest(v_otc) as x intersect select unnest(v_rx) as x
  ) d;
  if v_bad is not null then
    v_errors := array_append(v_errors,
      'key in both otc and prescription_only: ' || array_to_string(v_bad, ','));
  end if;

  -- equivalence_overrides.excluded must be an array of strings.
  if jsonb_typeof(p_payload->'equivalence_overrides'->'excluded') is distinct from 'array' then
    v_errors := array_append(v_errors, 'equivalence_overrides.excluded must be an array');
    v_excluded := '{}';
  else
    select coalesce(array_agg(upper(x)), '{}') into v_excluded
      from jsonb_array_elements_text(p_payload->'equivalence_overrides'->'excluded') x;
  end if;

  select array_agg(x) into v_bad from (
    select unnest(v_excluded) as x group by 1 having count(*) > 1
  ) d;
  if v_bad is not null then
    v_errors := array_append(v_errors, 'duplicate excluded keys: ' || array_to_string(v_bad, ','));
  end if;

  -- preferred groups: non-empty brand, non-empty ingredient set, brand not
  -- also excluded.
  if jsonb_typeof(p_payload->'equivalence_overrides'->'preferred') is distinct from 'array' then
    v_errors := array_append(v_errors, 'equivalence_overrides.preferred must be an array');
  else
    for v_item in
      select jsonb_array_elements(p_payload->'equivalence_overrides'->'preferred')
    loop
      v_brand := upper(btrim(coalesce(v_item->>'brand', '')));
      if v_brand = '' then
        v_errors := array_append(v_errors, 'preferred group has an empty brand');
      elsif v_brand = any(v_excluded) then
        v_errors := array_append(v_errors, 'preferred brand also excluded: ' || v_brand);
      end if;

      v_ings := v_item->'ingredients';
      if v_ings is null or jsonb_typeof(v_ings) <> 'array'
         or jsonb_array_length(v_ings) = 0 then
        v_errors := array_append(v_errors, 'preferred group has an empty ingredient set');
      end if;
    end loop;
  end if;

  if cardinality(v_errors) = 0 then
    return jsonb_build_object('ok', true, 'errors', '[]'::jsonb);
  end if;

  return jsonb_build_object('ok', false, 'errors', to_jsonb(v_errors));
end;
$$;

revoke all on function public.portal_validate_curation_payload(jsonb) from public;
revoke all on function public.portal_validate_curation_payload(jsonb) from anon;
revoke all on function public.portal_validate_curation_payload(jsonb) from service_role;

-- ============================================================================
-- portal_curation_publish (redefinition)
--   * stamps bundle_version/section versions/published_at into the payload
--   * validates the whole payload before inserting
-- ============================================================================

create or replace function public.portal_curation_publish(
  p_proposal_id uuid,
  p_notes text,
  p_request_id uuid
)
returns public.curation_releases
language plpgsql
security definer
set search_path = public, pg_temp
volatile
as $$
declare
  v_proposal public.curation_proposals;
  v_kind_perm text;
  v_release public.curation_releases;
  v_current public.curation_releases;
  v_payload jsonb;
  v_payload_text text;
  v_checksum text;
  v_validation jsonb;
  v_audit bigint;
  v_item public.curation_proposal_items;
  v_new_version int;
  v_published_at timestamptz := now();
begin
  select * into v_proposal from public.curation_proposals where id = p_proposal_id;
  if v_proposal is null then
    raise exception 'proposal_not_found' using errcode = 'P0002';
  end if;

  case v_proposal.kind
    when 'rx_status' then
      perform public.portal_require_permission('rx.publish');
      v_kind_perm := 'rx';
    else
      perform public.portal_require_permission('equivalence.publish');
      v_kind_perm := 'equivalence';
  end case;

  if p_request_id is not null
     and public.portal_write_already_done(p_request_id, v_kind_perm || '.published') then
    select * into v_release from public.curation_releases where id = v_proposal.published_release_id;
    return v_release;
  end if;

  if v_proposal.status <> 'approved'::public.curation_proposal_status then
    raise exception 'proposal_not_approved' using errcode = '42501';
  end if;

  if v_proposal.reviewed_by is null then
    raise exception 'proposal_not_reviewed' using errcode = '42501';
  end if;

  -- single concurrent publish: advisory lock per environment.
  perform pg_advisory_xact_lock(hashtext('wafra_curation_publish'));

  -- current release (or a fresh payload if none).
  select * into v_current from public.curation_releases
   order by bundle_version desc limit 1;

  -- stale base: the proposal must be based on the current release.
  if v_proposal.base_release_id is not null
     and v_proposal.base_release_id is distinct from v_current.id then
    raise exception 'stale_base' using errcode = '42501';
  end if;

  if v_current is null then
    v_payload := jsonb_build_object(
      'bundle_version', 1,
      'schema_version', 1,
      'rx_overrides', jsonb_build_object('version', 1, 'otc', '[]'::jsonb, 'prescription_only', '[]'::jsonb),
      'equivalence_overrides', jsonb_build_object('version', 1, 'excluded', '[]'::jsonb, 'preferred', '[]'::jsonb)
    );
  else
    v_payload := v_current.payload;
  end if;

  -- apply each item.
  for v_item in select * from public.curation_proposal_items where proposal_id = p_proposal_id loop
    case v_item.item_type
      when 'rx_set' then
        v_payload := public.portal_apply_rx_item(v_payload, v_item.match_key, v_item.value);
      when 'equivalence_exclude' then
        v_payload := public.portal_apply_equivalence_exclude(v_payload, v_item.match_key);
      when 'equivalence_prefer' then
        v_payload := public.portal_apply_equivalence_prefer(v_payload, v_item.match_key, v_item.value);
    end case;
  end loop;

  v_new_version := coalesce(v_current.bundle_version, 0) + 1;

  -- stamp the new version + published_at into the payload (plan section 6.3).
  v_payload := v_payload || jsonb_build_object(
    'bundle_version', v_new_version,
    'schema_version', 1,
    'published_at', to_char(v_published_at at time zone 'utc', 'YYYY-MM-DD"T"HH24:MI:SS"Z"')
  );
  v_payload := jsonb_set(v_payload, '{rx_overrides,version}', to_jsonb(v_new_version));
  v_payload := jsonb_set(v_payload, '{equivalence_overrides,version}', to_jsonb(v_new_version));

  -- validate the whole payload before writing anything.
  v_validation := public.portal_validate_curation_payload(v_payload);
  if (v_validation->>'ok') = 'false' then
    raise exception 'payload_validation_failed: %', v_validation->'errors';
  end if;

  v_payload_text := v_payload::text;
  v_checksum := encode(extensions.digest(v_payload_text::bytea, 'sha256'::text), 'hex');

  insert into public.curation_releases
    (bundle_version, schema_version, payload, payload_text, checksum,
     published_by, published_at, notes)
  values
    (v_new_version, 1, v_payload, v_payload_text, v_checksum,
     auth.uid(), v_published_at, p_notes)
  returning * into v_release;

  update public.curation_proposals
     set status = 'published', published_release_id = v_release.id, updated_at = now()
   where id = p_proposal_id;

  v_audit := public.portal_audit_write(
    v_kind_perm || '.published', 'curation_release', v_release.id::text,
    jsonb_build_object('bundle_version', coalesce(v_current.bundle_version, 0)),
    jsonb_build_object('bundle_version', v_release.bundle_version, 'checksum', v_checksum),
    p_request_id, p_notes
  );

  return v_release;
end;
$$;

revoke all on function public.portal_curation_publish(uuid, text, uuid) from public;
revoke all on function public.portal_curation_publish(uuid, text, uuid) from anon;
revoke all on function public.portal_curation_publish(uuid, text, uuid) from service_role;
revoke execute on function public.portal_curation_publish(uuid, text, uuid) from authenticated;
grant execute on function public.portal_curation_publish(uuid, text, uuid) to authenticated;
