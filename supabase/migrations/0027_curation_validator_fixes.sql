-- 0027_curation_validator_fixes.sql
-- Follow-up to 0021/0024 (both published, so no edits there).
--
-- 1. portal_validate_curation_item had an unescaped quoted string:
--      array_append(v_errors, "rx_set requires ... ('otc','prescription_only')")
--    Double quotes make that an *identifier*, so the branch raised
--    `column "..." does not exist` (42703) instead of returning a validation
--    message. It only fired for an rx_set item with a missing/invalid status,
--    which the Phase C tests never exercised. Fixed with a properly escaped
--    string literal.
--
-- 2. The payload helpers were marked IMMUTABLE but call jsonb_build_object,
--    which is STABLE. Re-marked STABLE so the planner never folds them.

alter function public.portal_apply_rx_item(jsonb, text, jsonb) stable;
alter function public.portal_apply_equivalence_exclude(jsonb, text) stable;
alter function public.portal_apply_equivalence_prefer(jsonb, text, jsonb) stable;
alter function public.portal_validate_curation_payload(jsonb) stable;

create or replace function public.portal_validate_curation_item(
  p_kind public.curation_kind,
  p_item_type public.curation_item_type,
  p_match_key text,
  p_value jsonb
)
returns jsonb
language plpgsql stable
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
        v_errors := array_append(v_errors,
          'rx_set requires value.status in (''otc'',''prescription_only'')');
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

-- internal helpers: no execute grant to portal roles.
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
revoke all on function public.portal_validate_curation_payload(jsonb) from public;
revoke all on function public.portal_validate_curation_payload(jsonb) from anon;
revoke all on function public.portal_validate_curation_payload(jsonb) from service_role;
