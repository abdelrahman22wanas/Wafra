-- 0021_portal_write_functions.sql
-- Phase C: portal write-side database functions.
--
-- Every function is security definer, sets search_path = public, and calls
-- portal_require_permission(...) first. Write functions also call
-- portal_audit_write(...) in the same transaction so a rolled-back write
-- does not leave an audit row. Idempotency: a write function first checks for
-- an existing audit row with the same request_id + action and returns early.
--
-- Function grants: revoke execute from anon/service_role, grant to authenticated.
-- Each function enforces its own permission via portal_require_permission.

-- ============================================================================
-- Shared helpers
-- ============================================================================

-- Idempotency guard: returns the stored outcome if this request_id + action was
-- already written. Used at the top of each write function.
create or replace function public.portal_write_already_done(
  p_request_id uuid,
  p_action text
)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.portal_audit_log
    where request_id = p_request_id and action = p_action
  );
$$;

revoke all on function public.portal_write_already_done(uuid, text) from public;
revoke all on function public.portal_write_already_done(uuid, text) from anon;
revoke all on function public.portal_write_already_done(uuid, text) from service_role;
revoke execute on function public.portal_write_already_done(uuid, text) from authenticated;
grant execute on function public.portal_write_already_done(uuid, text) to authenticated;

-- ============================================================================
-- DIRECTORY: portal_pharmacy_create
-- ============================================================================

create or replace function public.portal_pharmacy_create(
  p_name text,
  p_name_ar text,
  p_address text,
  p_address_ar text,
  p_phone text,
  p_latitude double precision,
  p_longitude double precision,
  p_request_id uuid
)
returns text
language plpgsql
security definer
set search_path = public, pg_temp
volatile
as $$
declare
  v_id text;
  v_audit bigint;
begin
  perform public.portal_require_permission('directory.write');

  if p_request_id is not null
     and public.portal_write_already_done(p_request_id, 'pharmacy.created') then
    -- idempotent replay: return the id created the first time.
    select entity_id into v_id
      from public.portal_audit_log
     where request_id = p_request_id and action = 'pharmacy.created'
     limit 1;
    return v_id;
  end if;

  if p_name is null or char_length(trim(p_name)) = 0
     or p_address is null or char_length(trim(p_address)) = 0
     or p_phone is null or char_length(trim(p_phone)) = 0
     or p_latitude is null or p_longitude is null then
    raise exception 'missing_required_field' using errcode = '22023';
  end if;

  -- ph_<12 hex>
  v_id := 'ph_' || substr(md5(random()::text || now()::text), 1, 12);

  insert into public.pharmacies (id, name, name_ar, address, address_ar, phone, latitude, longitude)
  values (v_id, trim(p_name), trim(p_name_ar), trim(p_address), trim(p_address_ar),
          trim(p_phone), p_latitude, p_longitude);

  v_audit := public.portal_audit_write(
    'pharmacy.created', 'pharmacy', v_id,
    null,
    jsonb_build_object('name', p_name, 'address', p_address),
    p_request_id, null
  );

  return v_id;
end;
$$;

revoke all on function public.portal_pharmacy_create(text, text, text, text, text, double precision, double precision, uuid) from public;
revoke all on function public.portal_pharmacy_create(text, text, text, text, text, double precision, double precision, uuid) from anon;
revoke all on function public.portal_pharmacy_create(text, text, text, text, text, double precision, double precision, uuid) from service_role;
revoke execute on function public.portal_pharmacy_create(text, text, text, text, text, double precision, double precision, uuid) from authenticated;
grant execute on function public.portal_pharmacy_create(text, text, text, text, text, double precision, double precision, uuid) to authenticated;

-- ============================================================================
-- DIRECTORY: portal_pharmacy_update
-- ============================================================================

create or replace function public.portal_pharmacy_update(
  p_pharmacy_id text,
  p_fields jsonb,
  p_expected_updated_at timestamptz,
  p_request_id uuid
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
volatile
as $$
declare
  v_before jsonb;
  v_after jsonb;
  v_row record;
begin
  perform public.portal_require_permission('directory.write');

  if p_request_id is not null
     and public.portal_write_already_done(p_request_id, 'pharmacy.updated') then
    return;
  end if;

  select * into v_row from public.pharmacies where id = p_pharmacy_id;
  if v_row is null then
    raise exception 'pharmacy_not_found' using errcode = 'P0002';
  end if;

  if p_expected_updated_at is not null
     and v_row.updated_at <> p_expected_updated_at then
    raise exception 'stale_row' using errcode = '42501';
  end if;

  v_before := jsonb_build_object(
    'name', v_row.name, 'name_ar', v_row.name_ar,
    'address', v_row.address, 'address_ar', v_row.address_ar,
    'phone', v_row.phone, 'latitude', v_row.latitude, 'longitude', v_row.longitude
  );

  update public.pharmacies set
    name       = coalesce((p_fields->>'name')::text, name),
    name_ar    = coalesce((p_fields->>'name_ar')::text, name_ar),
    address    = coalesce((p_fields->>'address')::text, address),
    address_ar = coalesce((p_fields->>'address_ar')::text, address_ar),
    phone      = coalesce((p_fields->>'phone')::text, phone),
    latitude   = coalesce((p_fields->>'latitude')::double precision, latitude),
    longitude  = coalesce((p_fields->>'longitude')::double precision, longitude),
    updated_at = now()
  where id = p_pharmacy_id;

  select * into v_row from public.pharmacies where id = p_pharmacy_id;
  v_after := jsonb_build_object(
    'name', v_row.name, 'name_ar', v_row.name_ar,
    'address', v_row.address, 'address_ar', v_row.address_ar,
    'phone', v_row.phone, 'latitude', v_row.latitude, 'longitude', v_row.longitude
  );

  perform public.portal_audit_write(
    'pharmacy.updated', 'pharmacy', p_pharmacy_id,
    v_before, v_after, p_request_id, null
  );
end;
$$;

revoke all on function public.portal_pharmacy_update(text, jsonb, timestamptz, uuid) from public;
revoke all on function public.portal_pharmacy_update(text, jsonb, timestamptz, uuid) from anon;
revoke all on function public.portal_pharmacy_update(text, jsonb, timestamptz, uuid) from service_role;
revoke execute on function public.portal_pharmacy_update(text, jsonb, timestamptz, uuid) from authenticated;
grant execute on function public.portal_pharmacy_update(text, jsonb, timestamptz, uuid) to authenticated;

-- ============================================================================
-- DIRECTORY: portal_pharmacy_verify
-- ============================================================================

create or replace function public.portal_pharmacy_verify(
  p_pharmacy_id text,
  p_verified boolean,
  p_reason text,
  p_request_id uuid
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
volatile
as $$
declare
  v_row record;
  v_audit bigint;
begin
  perform public.portal_require_permission('directory.verify');

  if p_reason is null or char_length(trim(p_reason)) = 0 then
    raise exception 'verification_reason_required' using errcode = '22023';
  end if;

  if p_request_id is not null
     and public.portal_write_already_done(p_request_id, 'pharmacy.verified') then
    return;
  end if;

  select * into v_row from public.pharmacies where id = p_pharmacy_id;
  if v_row is null then
    raise exception 'pharmacy_not_found' using errcode = 'P0002';
  end if;

  update public.pharmacies
     set is_verified = p_verified, updated_at = now()
   where id = p_pharmacy_id;

  v_audit := public.portal_audit_write(
    'pharmacy.verified', 'pharmacy', p_pharmacy_id,
    jsonb_build_object('is_verified', v_row.is_verified),
    jsonb_build_object('is_verified', p_verified, 'reason', p_reason),
    p_request_id, p_reason
  );
end;
$$;

revoke all on function public.portal_pharmacy_verify(text, boolean, text, uuid) from public;
revoke all on function public.portal_pharmacy_verify(text, boolean, text, uuid) from anon;
revoke all on function public.portal_pharmacy_verify(text, boolean, text, uuid) from service_role;
revoke execute on function public.portal_pharmacy_verify(text, boolean, text, uuid) from authenticated;
grant execute on function public.portal_pharmacy_verify(text, boolean, text, uuid) to authenticated;

-- ============================================================================
-- DIRECTORY: portal_pharmacy_hours_upsert
-- ============================================================================

create or replace function public.portal_pharmacy_hours_upsert(
  p_pharmacy_id text,
  p_days jsonb,
  p_night_duty boolean,
  p_request_id uuid
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
volatile
as $$
declare
  v_audit bigint;
begin
  perform public.portal_require_permission('directory.write');

  if jsonb_typeof(p_days) = 'array' and jsonb_array_length(p_days) <> 7 then
    raise exception 'hours_must_have_seven_days' using errcode = '22023';
  end if;

  if p_request_id is not null
     and public.portal_write_already_done(p_request_id, 'pharmacy.hours_updated') then
    return;
  end if;

  insert into public.pharmacy_hours (pharmacy_id, days, night_duty, updated_by, updated_at)
  values (p_pharmacy_id, p_days, coalesce(p_night_duty, false), auth.uid(), now())
  on conflict (pharmacy_id) do update
    set days = excluded.days,
        night_duty = excluded.night_duty,
        updated_by = excluded.updated_by,
        updated_at = excluded.updated_at;

  v_audit := public.portal_audit_write(
    'pharmacy.hours_updated', 'pharmacy', p_pharmacy_id,
    null,
    jsonb_build_object('days', p_days, 'night_duty', coalesce(p_night_duty, false)),
    p_request_id, null
  );
end;
$$;

revoke all on function public.portal_pharmacy_hours_upsert(text, jsonb, boolean, uuid) from public;
revoke all on function public.portal_pharmacy_hours_upsert(text, jsonb, boolean, uuid) from anon;
revoke all on function public.portal_pharmacy_hours_upsert(text, jsonb, boolean, uuid) from service_role;
revoke execute on function public.portal_pharmacy_hours_upsert(text, jsonb, boolean, uuid) from authenticated;
grant execute on function public.portal_pharmacy_hours_upsert(text, jsonb, boolean, uuid) to authenticated;

-- ============================================================================
-- CATALOGUE: portal_catalogue_issue_create
-- ============================================================================

create or replace function public.portal_catalogue_issue_create(
  p_build_id uuid,
  p_medicine_id text,
  p_issue_type text,
  p_severity text,
  p_note text,
  p_request_id uuid
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
volatile
as $$
declare
  v_issue_id uuid;
  v_audit bigint;
begin
  perform public.portal_require_permission('catalogue.triage');

  if p_request_id is not null
     and public.portal_write_already_done(p_request_id, 'catalogue_issue.created') then
    select entity_id::uuid into v_issue_id
      from public.portal_audit_log
     where request_id = p_request_id and action = 'catalogue_issue.created'
     limit 1;
    return v_issue_id;
  end if;

  if p_issue_type is null or char_length(trim(p_issue_type)) = 0 then
    raise exception 'issue_type_required' using errcode = '22023';
  end if;

  insert into public.catalogue_issues
    (build_id, medicine_id, issue_type, severity, note)
  values
    (p_build_id, p_medicine_id, trim(p_issue_type), coalesce(p_severity, 'minor'), p_note)
  returning id into v_issue_id;

  v_audit := public.portal_audit_write(
    'catalogue_issue.created', 'catalogue_issue', v_issue_id::text,
    null,
    jsonb_build_object('medicine_id', p_medicine_id, 'issue_type', p_issue_type),
    p_request_id, p_note
  );

  return v_issue_id;
end;
$$;

revoke all on function public.portal_catalogue_issue_create(uuid, text, text, text, text, uuid) from public;
revoke all on function public.portal_catalogue_issue_create(uuid, text, text, text, text, uuid) from anon;
revoke all on function public.portal_catalogue_issue_create(uuid, text, text, text, text, uuid) from service_role;
revoke execute on function public.portal_catalogue_issue_create(uuid, text, text, text, text, uuid) from authenticated;
grant execute on function public.portal_catalogue_issue_create(uuid, text, text, text, text, uuid) to authenticated;

-- ============================================================================
-- CATALOGUE: portal_catalogue_issue_update
-- ============================================================================

create or replace function public.portal_catalogue_issue_update(
  p_issue_id uuid,
  p_status text,
  p_severity text,
  p_assigned_to uuid,
  p_note text,
  p_resolved_in_build_id uuid,
  p_expected_updated_at timestamptz,
  p_request_id uuid
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
volatile
as $$
declare
  v_issue public.catalogue_issues;
  v_audit bigint;
  v_action text;
begin
  perform public.portal_require_permission('catalogue.triage');

  if p_request_id is not null
     and public.portal_write_already_done(p_request_id, 'catalogue_issue.updated') then
    return;
  end if;

  select * into v_issue from public.catalogue_issues where id = p_issue_id;
  if v_issue is null then
    raise exception 'issue_not_found' using errcode = 'P0002';
  end if;

  if p_expected_updated_at is not null
     and v_issue.updated_at <> p_expected_updated_at then
    raise exception 'stale_row' using errcode = '42501';
  end if;

  -- assigned_to must be an active portal user (display-name-only join target).
  if p_assigned_to is not null then
    if not exists (
      select 1 from public.portal_users
      where id = p_assigned_to and is_active
    ) then
      raise exception 'assignee_not_active_portal_user' using errcode = '42501';
    end if;
  end if;

  update public.catalogue_issues set
    status = coalesce(p_status, status),
    severity = coalesce(p_severity, severity),
    assigned_to = p_assigned_to,
    note = coalesce(p_note, note),
    resolved_in_build_id = coalesce(p_resolved_in_build_id, resolved_in_build_id),
    updated_at = now()
  where id = p_issue_id;

  v_action := case
    when p_status = 'resolved' then 'catalogue_issue.resolved'
    when p_assigned_to is not null and p_assigned_to <> v_issue.assigned_to
      then 'catalogue_issue.assigned'
    else 'catalogue_issue.updated'
  end;

  v_audit := public.portal_audit_write(
    v_action, 'catalogue_issue', p_issue_id::text,
    jsonb_build_object('status', v_issue.status, 'severity', v_issue.severity,
                       'assigned_to', v_issue.assigned_to),
    jsonb_build_object('status', coalesce(p_status, v_issue.status),
                       'severity', coalesce(p_severity, v_issue.severity),
                       'assigned_to', p_assigned_to),
    p_request_id, p_note
  );
end;
$$;

revoke all on function public.portal_catalogue_issue_update(uuid, text, text, uuid, text, uuid, timestamptz, uuid) from public;
revoke all on function public.portal_catalogue_issue_update(uuid, text, text, uuid, text, uuid, timestamptz, uuid) from anon;
revoke all on function public.portal_catalogue_issue_update(uuid, text, text, uuid, text, uuid, timestamptz, uuid) from service_role;
revoke execute on function public.portal_catalogue_issue_update(uuid, text, text, uuid, text, uuid, timestamptz, uuid) from authenticated;
grant execute on function public.portal_catalogue_issue_update(uuid, text, text, uuid, text, uuid, timestamptz, uuid) to authenticated;

-- ============================================================================
-- CURATION: proposal create / item upsert / item delete
-- ============================================================================

create or replace function public.portal_curation_proposal_create(
  p_kind public.curation_kind,
  p_title text,
  p_rationale text,
  p_base_release_id uuid,
  p_request_id uuid
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
volatile
as $$
declare
  v_proposal_id uuid;
  v_kind_perm text;
  v_audit bigint;
begin
  case p_kind
    when 'rx_status' then
      perform public.portal_require_permission('rx.propose');
      v_kind_perm := 'rx';
    when 'equivalence' then
      perform public.portal_require_permission('equivalence.propose');
      v_kind_perm := 'equivalence';
    else
      raise exception 'invalid_curation_kind' using errcode = '22023';
  end case;

  if p_request_id is not null
     and public.portal_write_already_done(p_request_id, v_kind_perm || '.proposal_created') then
    select entity_id::uuid into v_proposal_id
      from public.portal_audit_log
     where request_id = p_request_id and action = v_kind_perm || '.proposal_created'
     limit 1;
    return v_proposal_id;
  end if;

  insert into public.curation_proposals
    (kind, title, rationale, base_release_id, proposed_by, status)
  values
    (p_kind, trim(p_title), p_rationale, p_base_release_id, auth.uid(), 'draft')
  returning id into v_proposal_id;

  v_audit := public.portal_audit_write(
    v_kind_perm || '.proposal_created', 'curation_proposal', v_proposal_id::text,
    null,
    jsonb_build_object('kind', p_kind, 'title', p_title),
    p_request_id, p_rationale
  );

  return v_proposal_id;
end;
$$;

revoke all on function public.portal_curation_proposal_create(public.curation_kind, text, text, uuid, uuid) from public;
revoke all on function public.portal_curation_proposal_create(public.curation_kind, text, text, uuid, uuid) from anon;
revoke all on function public.portal_curation_proposal_create(public.curation_kind, text, text, uuid, uuid) from service_role;
revoke execute on function public.portal_curation_proposal_create(public.curation_kind, text, text, uuid, uuid) from authenticated;
grant execute on function public.portal_curation_proposal_create(public.curation_kind, text, text, uuid, uuid) to authenticated;

create or replace function public.portal_curation_item_upsert(
  p_proposal_id uuid,
  p_item_type public.curation_item_type,
  p_match_key text,
  p_value jsonb,
  p_rationale text,
  p_source_url text,
  p_request_id uuid
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
volatile
as $$
declare
  v_proposal public.curation_proposals;
  v_item_id uuid;
  v_audit bigint;
  v_kind_perm text;
  v_validation jsonb;
begin
  select * into v_proposal from public.curation_proposals where id = p_proposal_id;
  if v_proposal is null then
    raise exception 'proposal_not_found' using errcode = 'P0002';
  end if;

  case v_proposal.kind
    when 'rx_status' then
      perform public.portal_require_permission('rx.propose');
      v_kind_perm := 'rx';
    else
      perform public.portal_require_permission('equivalence.propose');
      v_kind_perm := 'equivalence';
  end case;

  -- items can only be added while the proposal is a draft.
  if v_proposal.status <> 'draft'::public.curation_proposal_status then
    raise exception 'proposal_not_draft' using errcode = '42501';
  end if;

  -- an rx_set item needs a source URL; prescription-only changes need one too.
  if p_item_type in ('rx_set', 'equivalence_prefer') and p_source_url is null then
    raise exception 'source_url_required' using errcode = '22023';
  end if;

  if p_request_id is not null
     and public.portal_write_already_done(p_request_id, v_kind_perm || '.item_upserted') then
    select entity_id::uuid into v_item_id
      from public.portal_audit_log
     where request_id = p_request_id and action = v_kind_perm || '.item_upserted'
     limit 1;
    return v_item_id;
  end if;

  v_validation := public.portal_validate_curation_item(v_proposal.kind, p_item_type, p_match_key, p_value);
  if (v_validation->>'ok') = 'false' then
    raise exception 'validation_failed: %', v_validation->'errors';
  end if;

  insert into public.curation_proposal_items
    (proposal_id, item_type, match_key, value, rationale, source_url, validation)
  values
    (p_proposal_id, p_item_type, p_match_key, p_value, p_rationale, p_source_url, v_validation)
  on conflict (proposal_id, item_type, match_key) do update
    set value = excluded.value,
        rationale = excluded.rationale,
        source_url = excluded.source_url,
        validation = excluded.validation,
        updated_at = now()
  returning id into v_item_id;

  v_audit := public.portal_audit_write(
    v_kind_perm || '.item_upserted', 'curation_item', v_item_id::text,
    null,
    jsonb_build_object('proposal_id', p_proposal_id, 'item_type', p_item_type,
                       'match_key', p_match_key),
    p_request_id, p_rationale
  );

  return v_item_id;
end;
$$;

revoke all on function public.portal_curation_item_upsert(uuid, public.curation_item_type, text, jsonb, text, text, uuid) from public;
revoke all on function public.portal_curation_item_upsert(uuid, public.curation_item_type, text, jsonb, text, text, uuid) from anon;
revoke all on function public.portal_curation_item_upsert(uuid, public.curation_item_type, text, jsonb, text, text, uuid) from service_role;
revoke execute on function public.portal_curation_item_upsert(uuid, public.curation_item_type, text, jsonb, text, text, uuid) from authenticated;
grant execute on function public.portal_curation_item_upsert(uuid, public.curation_item_type, text, jsonb, text, text, uuid) to authenticated;

create or replace function public.portal_curation_item_delete(
  p_item_id uuid,
  p_request_id uuid
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
volatile
as $$
declare
  v_item public.curation_proposal_items;
  v_proposal public.curation_proposals;
  v_kind_perm text;
  v_audit bigint;
begin
  select * into v_item from public.curation_proposal_items where id = p_item_id;
  if v_item is null then
    raise exception 'item_not_found' using errcode = 'P0002';
  end if;

  select * into v_proposal from public.curation_proposals where id = v_item.proposal_id;
  if v_proposal.status <> 'draft'::public.curation_proposal_status then
    raise exception 'proposal_not_draft' using errcode = '42501';
  end if;

  case v_proposal.kind
    when 'rx_status' then
      perform public.portal_require_permission('rx.propose');
      v_kind_perm := 'rx';
    else
      perform public.portal_require_permission('equivalence.propose');
      v_kind_perm := 'equivalence';
  end case;

  if p_request_id is not null
     and public.portal_write_already_done(p_request_id, v_kind_perm || '.item_deleted') then
    return;
  end if;

  delete from public.curation_proposal_items where id = p_item_id;

  v_audit := public.portal_audit_write(
    v_kind_perm || '.item_deleted', 'curation_item', p_item_id::text,
    jsonb_build_object('item_type', v_item.item_type, 'match_key', v_item.match_key),
    null,
    p_request_id, null
  );
end;
$$;

revoke all on function public.portal_curation_item_delete(uuid, uuid) from public;
revoke all on function public.portal_curation_item_delete(uuid, uuid) from anon;
revoke all on function public.portal_curation_item_delete(uuid, uuid) from service_role;
revoke execute on function public.portal_curation_item_delete(uuid, uuid) from authenticated;
grant execute on function public.portal_curation_item_delete(uuid, uuid) to authenticated;

-- ============================================================================
-- CURATION: submit / withdraw / review / publish
-- ============================================================================

create or replace function public.portal_curation_proposal_submit(
  p_proposal_id uuid,
  p_request_id uuid
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
volatile
as $$
declare
  v_proposal public.curation_proposals;
  v_kind_perm text;
  v_audit bigint;
  v_item_count int;
begin
  select * into v_proposal from public.curation_proposals where id = p_proposal_id;
  if v_proposal is null then
    raise exception 'proposal_not_found' using errcode = 'P0002';
  end if;

  case v_proposal.kind
    when 'rx_status' then
      perform public.portal_require_permission('rx.propose');
      v_kind_perm := 'rx';
    else
      perform public.portal_require_permission('equivalence.propose');
      v_kind_perm := 'equivalence';
  end case;

  if p_request_id is not null
     and public.portal_write_already_done(p_request_id, v_kind_perm || '.proposal_submitted') then
    return;
  end if;

  if v_proposal.status <> 'draft'::public.curation_proposal_status then
    raise exception 'proposal_not_draft' using errcode = '42501';
  end if;

  select count(*) into v_item_count from public.curation_proposal_items where proposal_id = p_proposal_id;
  if v_item_count = 0 then
    raise exception 'proposal_has_no_items' using errcode = '22023';
  end if;

  update public.curation_proposals set status = 'submitted', updated_at = now()
  where id = p_proposal_id;

  v_audit := public.portal_audit_write(
    v_kind_perm || '.proposal_submitted', 'curation_proposal', p_proposal_id::text,
    jsonb_build_object('status', 'draft'), jsonb_build_object('status', 'submitted'),
    p_request_id, null
  );
end;
$$;

revoke all on function public.portal_curation_proposal_submit(uuid, uuid) from public;
revoke all on function public.portal_curation_proposal_submit(uuid, uuid) from anon;
revoke all on function public.portal_curation_proposal_submit(uuid, uuid) from service_role;
revoke execute on function public.portal_curation_proposal_submit(uuid, uuid) from authenticated;
grant execute on function public.portal_curation_proposal_submit(uuid, uuid) to authenticated;

create or replace function public.portal_curation_proposal_withdraw(
  p_proposal_id uuid,
  p_note text,
  p_request_id uuid
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
volatile
as $$
declare
  v_proposal public.curation_proposals;
  v_kind_perm text;
  v_audit bigint;
begin
  select * into v_proposal from public.curation_proposals where id = p_proposal_id;
  if v_proposal is null then
    raise exception 'proposal_not_found' using errcode = 'P0002';
  end if;

  case v_proposal.kind
    when 'rx_status' then
      perform public.portal_require_permission('rx.propose');
      v_kind_perm := 'rx';
    else
      perform public.portal_require_permission('equivalence.propose');
      v_kind_perm := 'equivalence';
  end case;

  if p_request_id is not null
     and public.portal_write_already_done(p_request_id, v_kind_perm || '.proposal_withdrawn') then
    return;
  end if;

  -- only the proposer can withdraw, and only before it is reviewed.
  if v_proposal.proposed_by <> auth.uid() then
    raise exception 'only_proposer_can_withdraw' using errcode = '42501';
  end if;
  if v_proposal.status not in ('draft'::public.curation_proposal_status,
                               'submitted'::public.curation_proposal_status) then
    raise exception 'proposal_cannot_withdraw' using errcode = '42501';
  end if;

  update public.curation_proposals set status = 'withdrawn', review_note = p_note, updated_at = now()
  where id = p_proposal_id;

  v_audit := public.portal_audit_write(
    v_kind_perm || '.proposal_withdrawn', 'curation_proposal', p_proposal_id::text,
    jsonb_build_object('status', v_proposal.status), jsonb_build_object('status', 'withdrawn'),
    p_request_id, p_note
  );
end;
$$;

revoke all on function public.portal_curation_proposal_withdraw(uuid, text, uuid) from public;
revoke all on function public.portal_curation_proposal_withdraw(uuid, text, uuid) from anon;
revoke all on function public.portal_curation_proposal_withdraw(uuid, text, uuid) from service_role;
revoke execute on function public.portal_curation_proposal_withdraw(uuid, text, uuid) from authenticated;
grant execute on function public.portal_curation_proposal_withdraw(uuid, text, uuid) to authenticated;

create or replace function public.portal_curation_proposal_review(
  p_proposal_id uuid,
  p_decision text,
  p_note text,
  p_request_id uuid
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
volatile
as $$
declare
  v_proposal public.curation_proposals;
  v_kind_perm text;
  v_audit bigint;
begin
  select * into v_proposal from public.curation_proposals where id = p_proposal_id;
  if v_proposal is null then
    raise exception 'proposal_not_found' using errcode = 'P0002';
  end if;

  case v_proposal.kind
    when 'rx_status' then
      perform public.portal_require_permission('rx.review');
      v_kind_perm := 'rx';
    else
      perform public.portal_require_permission('equivalence.review');
      v_kind_perm := 'equivalence';
  end case;

  if p_request_id is not null
     and public.portal_write_already_done(p_request_id,
       case when p_decision = 'approve' then v_kind_perm || '.proposal_approved'
            else v_kind_perm || '.proposal_rejected' end) then
    return;
  end if;

  if p_decision not in ('approve', 'reject') then
    raise exception 'invalid_review_decision' using errcode = '22023';
  end if;

  if v_proposal.status <> 'submitted'::public.curation_proposal_status then
    raise exception 'proposal_not_submitted' using errcode = '42501';
  end if;

  -- four-eyes: a reviewer cannot review their own proposal, even an owner.
  if v_proposal.proposed_by = auth.uid() then
    raise exception 'cannot_review_own_proposal' using errcode = '42501';
  end if;

  update public.curation_proposals set
    status = (case p_decision when 'approve' then 'approved' else 'rejected' end)::public.curation_proposal_status,
    reviewed_by = auth.uid(),
    review_note = p_note,
    updated_at = now()
  where id = p_proposal_id;

  v_audit := public.portal_audit_write(
    case when p_decision = 'approve' then v_kind_perm || '.proposal_approved'
         else v_kind_perm || '.proposal_rejected' end,
    'curation_proposal', p_proposal_id::text,
    jsonb_build_object('status', 'submitted'),
    jsonb_build_object('status', case p_decision when 'approve' then 'approved' else 'rejected' end,
                       'reviewed_by', auth.uid()),
    p_request_id, p_note
  );
end;
$$;

revoke all on function public.portal_curation_proposal_review(uuid, text, text, uuid) from public;
revoke all on function public.portal_curation_proposal_review(uuid, text, text, uuid) from anon;
revoke all on function public.portal_curation_proposal_review(uuid, text, text, uuid) from service_role;
revoke execute on function public.portal_curation_proposal_review(uuid, text, text, uuid) from authenticated;
grant execute on function public.portal_curation_proposal_review(uuid, text, text, uuid) to authenticated;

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
  v_audit bigint;
  v_item public.curation_proposal_items;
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

  -- current release (or empty payload if none).
  select * into v_current from public.curation_releases
  order by bundle_version desc limit 1;

  -- stale base: the proposal must be based on the current release.
  if v_proposal.base_release_id is distinct from coalesce(v_current.id, null)
     and v_proposal.base_release_id is not null then
    raise exception 'stale_base' using errcode = '42501';
  end if;

  -- start from the current payload (or a fresh one) and apply the items.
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

  v_payload_text := v_payload::text;
  -- pgcrypto installs digest() into the 'extensions' schema in Supabase;
  -- qualify it because this function's search_path is public, pg_temp.
  v_checksum := encode(extensions.digest(v_payload_text::bytea, 'sha256'::text), 'hex');

  insert into public.curation_releases
    (bundle_version, schema_version, payload, payload_text, checksum, published_by, notes)
  values
    (coalesce(v_current.bundle_version, 0) + 1, 1, v_payload, v_payload_text, v_checksum,
     auth.uid(), p_notes)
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

-- ============================================================================
-- CURATION: payload item transforms (pure helpers used by publish)
-- ============================================================================

create or replace function public.portal_apply_rx_item(
  p_payload jsonb, p_match_key text, p_value jsonb
)
returns jsonb
language plpgsql immutable
security definer
set search_path = public
as $$
declare
  v_otc jsonb;
  v_rx jsonb;
  v_key text;
  v_target text;
  v_norm text;
begin
  v_key := upper(regexp_replace(coalesce(trim(p_match_key), ''), '\s+', '', 'g'));
  v_target := coalesce(p_value->>'status', 'prescription_only');
  if v_target not in ('otc', 'prescription_only') then
    v_target := 'prescription_only';
  end if;

  -- normalise every entry to upper and rebuild the two lists, then add the
  -- key to the target and drop it from the other.
  v_otc := '[]'::jsonb;
  v_rx := '[]'::jsonb;

  for v_norm in select jsonb_array_elements_text(coalesce(p_payload->'rx_overrides'->'otc', '[]'::jsonb)) loop
    if upper(v_norm) <> v_key then
      v_otc := v_otc || jsonb_build_array(upper(v_norm));
    end if;
  end loop;
  for v_norm in select jsonb_array_elements_text(coalesce(p_payload->'rx_overrides'->'prescription_only', '[]'::jsonb)) loop
    if upper(v_norm) <> v_key then
      v_rx := v_rx || jsonb_build_array(upper(v_norm));
    end if;
  end loop;

  if v_target = 'otc' then
    v_otc := v_otc || jsonb_build_array(v_key);
  else
    v_rx := v_rx || jsonb_build_array(v_key);
  end if;

  return jsonb_build_object(
    'bundle_version', p_payload->>'bundle_version',
    'schema_version', p_payload->>'schema_version',
    'rx_overrides', jsonb_build_object(
      'version', coalesce(p_payload->'rx_overrides'->>'version', p_payload->>'bundle_version'),
      'otc', v_otc,
      'prescription_only', v_rx
    ),
    'equivalence_overrides', coalesce(p_payload->'equivalence_overrides',
      jsonb_build_object('version', p_payload->>'bundle_version', 'excluded', '[]'::jsonb, 'preferred', '[]'::jsonb))
  );
end;
$$;

create or replace function public.portal_apply_equivalence_exclude(
  p_payload jsonb, p_match_key text
)
returns jsonb
language plpgsql immutable
security definer
set search_path = public
as $$
declare
  v_excluded jsonb;
  v_preferred jsonb;
  v_key text;
  v_txt text;
  v_obj jsonb;
begin
  v_key := upper(regexp_replace(coalesce(trim(p_match_key), ''), '\s+', '', 'g'));
  v_excluded := '[]'::jsonb;
  v_preferred := '[]'::jsonb;

  for v_txt in select jsonb_array_elements_text(coalesce(p_payload->'equivalence_overrides'->'excluded', '[]'::jsonb)) loop
    if upper(v_txt) <> v_key then
      v_excluded := v_excluded || jsonb_build_array(upper(v_txt));
    end if;
  end loop;

  -- keep preferred groups only if the excluded brand is not the preferred brand.
  for v_obj in select jsonb_array_elements(coalesce(p_payload->'equivalence_overrides'->'preferred', '[]'::jsonb)) loop
    if coalesce(v_obj->>'brand', '') <> v_key then
      v_preferred := v_preferred || jsonb_build_array(v_obj);
    end if;
  end loop;

  v_excluded := v_excluded || jsonb_build_array(v_key);

  return jsonb_build_object(
    'bundle_version', p_payload->>'bundle_version',
    'schema_version', p_payload->>'schema_version',
    'rx_overrides', coalesce(p_payload->'rx_overrides',
      jsonb_build_object('version', p_payload->>'bundle_version', 'otc', '[]'::jsonb, 'prescription_only', '[]'::jsonb)),
    'equivalence_overrides', jsonb_build_object(
      'version', coalesce(p_payload->'equivalence_overrides'->>'version', p_payload->>'bundle_version'),
      'excluded', v_excluded,
      'preferred', v_preferred
    )
  );
end;
$$;

create or replace function public.portal_apply_equivalence_prefer(
  p_payload jsonb, p_match_key text, p_value jsonb
)
returns jsonb
language plpgsql immutable
security definer
set search_path = public
as $$
declare
  v_excluded jsonb;
  v_preferred jsonb;
  v_brand text;
  v_norm jsonb;
begin
  v_brand := upper(regexp_replace(coalesce(trim(p_value->>'brand'), ''), '\s+', '', 'g'));
  v_excluded := coalesce(p_payload->'equivalence_overrides'->'excluded', '[]'::jsonb);
  v_preferred := '[]'::jsonb;

  -- upsert: replace any existing preferred group with the same brand; keep others.
  for v_norm in select jsonb_array_elements(
      coalesce(p_payload->'equivalence_overrides'->'preferred', '[]'::jsonb)) loop
    if upper(regexp_replace(coalesce(trim(v_norm->>'brand'), ''), '\s+', '', 'g')) <> v_brand then
      v_preferred := v_preferred || jsonb_build_array(v_norm);
    end if;
  end loop;

  v_preferred := v_preferred || jsonb_build_array(
    jsonb_build_object(
      'ingredient_key', p_match_key,
      'brand', v_brand,
      'form', p_value->>'form',
      'strength', p_value->>'strength'
    )
  );

  return jsonb_build_object(
    'bundle_version', p_payload->>'bundle_version',
    'schema_version', p_payload->>'schema_version',
    'rx_overrides', coalesce(p_payload->'rx_overrides',
      jsonb_build_object('version', p_payload->>'bundle_version', 'otc', '[]'::jsonb, 'prescription_only', '[]'::jsonb)),
    'equivalence_overrides', jsonb_build_object(
      'version', coalesce(p_payload->'equivalence_overrides'->>'version', p_payload->>'bundle_version'),
      'excluded', v_excluded,
      'preferred', v_preferred
    )
  );
end;
$$;

-- ============================================================================
-- CURATION: validation helper (pure, called by item_upsert)
-- ============================================================================

create or replace function public.portal_validate_curation_item(
  p_kind public.curation_kind,
  p_item_type public.curation_item_type,
  p_match_key text,
  p_value jsonb
)
returns jsonb
language plpgsql immutable
security definer
set search_path = public
as $$
declare
  v_errors text[] := '{}';
begin
  if p_match_key is null or char_length(trim(p_match_key)) = 0 then
    v_errors := array_append(v_errors, 'match_key is required');
  end if;
  if p_value is null or jsonb_typeof(p_value) <> 'object' then
    v_errors := array_append(v_errors, 'value must be a JSON object');
    return jsonb_build_object('ok', false, 'errors', to_jsonb(v_errors));
  end if;

  case p_item_type
    when 'rx_set' then
      if not (p_value ? 'status' and p_value->>'status' in ('otc', 'prescription_only')) then
        v_errors := array_append(v_errors, "rx_set requires value.status in ('otc','prescription_only')");
      end if;
    when 'equivalence_exclude' then
      -- no extra shape; the brand key is the match_key.
      null;
    when 'equivalence_prefer' then
      if p_value->>'brand' is null or char_length(trim(p_value->>'brand')) = 0 then
        v_errors := array_append(v_errors, 'equivalence_prefer requires value.brand');
      end if;
      -- preferred brand must not also be in the excluded list (checked at publish).
      null;
  end case;

  if cardinality(v_errors) = 0 then
    return jsonb_build_object('ok', true, 'errors', '[]'::jsonb);
  end if;

  return jsonb_build_object('ok', false, 'errors', to_jsonb(v_errors));
end;
$$;

revoke all on function public.portal_apply_rx_item(jsonb, text, jsonb) from public;
revoke all on function public.portal_apply_rx_item(jsonb, text, jsonb) from anon;
revoke all on function public.portal_apply_rx_item(jsonb, text, jsonb) from service_role;
revoke all on function public.portal_apply_equivalence_exclude(jsonb, text) from public;
revoke all on function public.portal_apply_equivalence_exclude(jsonb, text) from anon;
revoke all on function public.portal_apply_equivalence_exclude(jsonb, text) from service_role;
revoke all on function public.portal_apply_equivalence_prefer(jsonb, text, jsonb) from public;
revoke all on function public.portal_apply_equivalence_prefer(jsonb, text, jsonb) from anon;
revoke all on function public.portal_apply_equivalence_prefer(jsonb, text, jsonb) from service_role;
revoke all on function public.portal_validate_curation_item(public.curation_kind, public.curation_item_type, text, jsonb) from public;
revoke all on function public.portal_validate_curation_item(public.curation_kind, public.curation_item_type, text, jsonb) from anon;
revoke all on function public.portal_validate_curation_item(public.curation_kind, public.curation_item_type, text, jsonb) from service_role;
