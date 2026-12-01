-- Bring curation reads in line with WEB_PORTAL_PLAN.md §3.3.6.
-- The old functions returned synthetic stock-update rows, which cannot show
-- what a curation proposal will publish.

drop function if exists public.portal_curation_current_release();

create function public.portal_curation_current_release()
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
stable
as $$
declare
  v_release public.curation_releases;
begin
  perform public.portal_require_permission('rx.read');

  select *
    into v_release
  from public.curation_releases r
  order by r.bundle_version desc
  limit 1;

  if v_release.id is null then
    return null;
  end if;

  return jsonb_build_object(
    'id', v_release.id,
    'bundle_version', v_release.bundle_version,
    'schema_version', v_release.schema_version,
    'payload', v_release.payload,
    'checksum', v_release.checksum,
    'published_at', v_release.published_at
  );
end;
$$;

revoke all on function public.portal_curation_current_release() from public;
revoke all on function public.portal_curation_current_release() from anon;
revoke all on function public.portal_curation_current_release() from service_role;
revoke execute on function public.portal_curation_current_release() from authenticated;
grant execute on function public.portal_curation_current_release() to authenticated;

-- CREATE OR REPLACE cannot change a TABLE return type to jsonb, so remove the
-- legacy stock-diff signature before adding the proposal-diff contract.
drop function if exists public.portal_curation_diff(text, text);
drop function if exists public.portal_curation_diff(uuid);

create function public.portal_curation_diff(p_proposal_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
stable
as $$
declare
  v_proposal public.curation_proposals;
  v_current public.curation_releases;
  v_base public.curation_releases;
  v_payload jsonb;
  v_items jsonb;
  v_item public.curation_proposal_items;
  v_permission text;
begin
  select * into v_proposal
  from public.curation_proposals
  where id = p_proposal_id;

  if not found then
    raise exception 'proposal_not_found' using errcode = 'P0002';
  end if;

  v_permission := case v_proposal.kind
    when 'rx_status' then 'rx.read'
    else 'equivalence.read'
  end;
  perform public.portal_require_permission(v_permission);

  select * into v_current
  from public.curation_releases
  order by bundle_version desc
  limit 1;

  if v_proposal.base_release_id is not null then
    select * into v_base
    from public.curation_releases
    where id = v_proposal.base_release_id;
  end if;

  if v_current.id is null then
    v_payload := jsonb_build_object(
      'bundle_version', 1,
      'schema_version', 1,
      'rx_overrides', jsonb_build_object(
        'version', 1, 'otc', '[]'::jsonb, 'prescription_only', '[]'::jsonb
      ),
      'equivalence_overrides', jsonb_build_object(
        'version', 1, 'excluded', '[]'::jsonb, 'preferred', '[]'::jsonb
      )
    );
  else
    v_payload := v_current.payload;
  end if;

  for v_item in
    select * from public.curation_proposal_items
    where proposal_id = p_proposal_id
    order by created_at, id
  loop
    case v_item.item_type
      when 'rx_set' then
        v_payload := public.portal_apply_rx_item(
          v_payload, v_item.match_key, v_item.value
        );
      when 'equivalence_exclude' then
        v_payload := public.portal_apply_equivalence_exclude(
          v_payload, v_item.match_key
        );
      when 'equivalence_prefer' then
        v_payload := public.portal_apply_equivalence_prefer(
          v_payload, v_item.match_key, v_item.value
        );
    end case;
  end loop;

  select coalesce(
    jsonb_agg(to_jsonb(i) order by i.created_at, i.id), '[]'::jsonb
  ) into v_items
  from public.curation_proposal_items i
  where i.proposal_id = p_proposal_id;

  return jsonb_build_object(
    'proposal', jsonb_build_object(
      'id', v_proposal.id,
      'kind', v_proposal.kind,
      'status', v_proposal.status,
      'title', v_proposal.title,
      'rationale', v_proposal.rationale,
      'base_release_id', v_proposal.base_release_id,
      'proposed_by', v_proposal.proposed_by,
      'reviewed_by', v_proposal.reviewed_by,
      'review_note', v_proposal.review_note,
      'published_release_id', v_proposal.published_release_id,
      'created_at', v_proposal.created_at,
      'updated_at', v_proposal.updated_at
    ),
    'base_release', case when v_base.id is null then null else jsonb_build_object(
      'id', v_base.id,
      'bundle_version', v_base.bundle_version,
      'payload', v_base.payload
    ) end,
    'current_release', case when v_current.id is null then null else jsonb_build_object(
      'id', v_current.id,
      'bundle_version', v_current.bundle_version,
      'payload', v_current.payload
    ) end,
    'stale_base', v_proposal.base_release_id is not null
      and v_proposal.base_release_id is distinct from v_current.id,
    'items', v_items,
    'proposed_payload', v_payload,
    'validation', public.portal_validate_curation_payload(v_payload)
  );
end;
$$;

revoke all on function public.portal_curation_diff(uuid) from public;
revoke all on function public.portal_curation_diff(uuid) from anon;
revoke all on function public.portal_curation_diff(uuid) from service_role;
revoke execute on function public.portal_curation_diff(uuid) from authenticated;
grant execute on function public.portal_curation_diff(uuid) to authenticated;
