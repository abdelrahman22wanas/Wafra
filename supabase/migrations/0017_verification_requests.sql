-- 0017_verification_requests.sql
create type public.verification_request_status as enum
  ('pending', 'needs_info', 'approved', 'rejected', 'withdrawn');

-- Deviation from the appendix sketch: pharmacy_id is nullable so legacy
-- rejected/needs_info rows can exist before a pharmacy is chosen. An approved
-- row always requires a pharmacy (approved_request_requires_pharmacy).
create table public.pharmacist_verification_requests (
  id           uuid primary key default gen_random_uuid(),
  profile_id   uuid not null references public.profiles(id) on delete cascade,
  pharmacy_id  text references public.pharmacies(id) on delete cascade,
  status       public.verification_request_status not null default 'pending',
  source       text not null default 'request'
                 check (source in ('request', 'legacy')),
  evidence_url text,
  note         text check (note is null or char_length(note) <= 500),
  submitted_at timestamptz not null default now(),
  reviewed_by  uuid references auth.users(id) on delete set null,
  reviewed_at  timestamptz,
  review_note  text check (review_note is null or char_length(review_note) <= 500),
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  constraint approved_request_requires_pharmacy
    check (status <> 'approved' or pharmacy_id is not null)
);

create unique index verification_requests_one_open_per_profile
  on public.pharmacist_verification_requests (profile_id)
  where status in ('pending', 'needs_info');

create index verification_requests_status_idx
  on public.pharmacist_verification_requests (status, submitted_at);

create trigger verification_requests_touch_updated_at
  before update on public.pharmacist_verification_requests
  for each row execute function public.touch_updated_at();

-- Function-only table: RLS enabled with no policies as a deny-by-default
-- backstop, and no direct grants to anon/authenticated.
alter table public.pharmacist_verification_requests enable row level security;

revoke all on public.pharmacist_verification_requests from anon, authenticated;

-- Phone masking ------------------------------------------------------------

create or replace function public.portal_mask_phone(p_phone text)
returns text
language sql
immutable
as $$
  select case
    when p_phone is null or p_phone = '' then null
    when length(p_phone) <= 6 then repeat('*', length(p_phone))
    else left(p_phone, 3) || repeat('*', length(p_phone) - 6)
         || right(p_phone, 3)
  end;
$$;

-- Approvals queue ----------------------------------------------------------

create or replace function public.portal_approvals_queue(
  p_status text default null,
  p_query text default null,
  p_limit int default 50,
  p_offset int default 0
)
returns table (
  profile_id   uuid,
  request_id   uuid,
  display_name text,
  phone_masked text,
  pharmacy_id  text,
  pharmacy_name text,
  submitted_at timestamptz,
  status       text,
  source       text
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_status text := coalesce(nullif(lower(trim(p_status)), ''), 'pending');
  v_query  text := nullif(trim(coalesce(p_query, '')), '');
  v_limit  int  := least(greatest(coalesce(p_limit, 50), 1), 200);
  v_offset int  := greatest(coalesce(p_offset, 0), 0);
begin
  perform public.portal_require_permission('approvals.read');

  if v_status not in ('pending', 'needs_info', 'decided', 'all') then
    raise exception 'invalid_status' using errcode = 'P0001';
  end if;

  return query
  with request_rows as (
    select
      r.profile_id,
      r.id as request_id,
      p.display_name,
      public.portal_mask_phone(p.phone_e164) as phone_masked,
      r.pharmacy_id,
      ph.name as pharmacy_name,
      r.submitted_at,
      r.status::text as status,
      r.source
    from public.pharmacist_verification_requests r
    join public.profiles p on p.id = r.profile_id
    left join public.pharmacies ph on ph.id = r.pharmacy_id
    where case v_status
            when 'pending' then r.status = 'pending'
            when 'needs_info' then r.status = 'needs_info'
            when 'decided' then r.status in ('approved', 'rejected', 'withdrawn')
            else true
          end
      and (
        v_query is null
        or p.display_name ilike '%' || v_query || '%'
        or p.phone_e164 ilike '%' || v_query || '%'
        or ph.name ilike '%' || v_query || '%'
        or ph.name_ar ilike '%' || v_query || '%'
      )
  ),
  legacy_rows as (
    select
      p.id as profile_id,
      null::uuid as request_id,
      p.display_name,
      public.portal_mask_phone(p.phone_e164) as phone_masked,
      p.pharmacy_id,
      ph.name as pharmacy_name,
      coalesce(p.role_confirmed_at, p.created_at) as submitted_at,
      'pending'::text as status,
      'legacy'::text as source
    from public.profiles p
    left join public.pharmacies ph on ph.id = p.pharmacy_id
    where v_status in ('pending', 'all')
      and p.role = 'pharmacist'
      and p.role_confirmed_at is not null
      and p.pharmacy_verified = false
      and not exists (
        select 1
        from public.pharmacist_verification_requests r
        where r.profile_id = p.id
      )
      and (
        v_query is null
        or p.display_name ilike '%' || v_query || '%'
        or p.phone_e164 ilike '%' || v_query || '%'
        or ph.name ilike '%' || v_query || '%'
        or ph.name_ar ilike '%' || v_query || '%'
      )
  )
  select q.*
  from (
    select * from request_rows
    union all
    select * from legacy_rows
  ) q
  order by q.submitted_at desc nulls last, q.profile_id
  limit v_limit offset v_offset;
end;
$$;

-- Approval detail ----------------------------------------------------------

create or replace function public.portal_approval_detail(
  p_profile_id uuid,
  p_reveal_reason text default null,
  p_request_id uuid default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile  public.profiles;
  v_phone    text;
  v_requests jsonb;
  v_audit    jsonb;
  v_reason   text := nullif(trim(coalesce(p_reveal_reason, '')), '');
begin
  perform public.portal_require_permission('approvals.read');

  select * into v_profile
  from public.profiles
  where id = p_profile_id;

  if not found then
    raise exception 'profile_not_found' using errcode = 'P0002';
  end if;

  if v_reason is not null then
    perform public.portal_require_permission('approvals.reveal_contact');

    if char_length(v_reason) < 3 then
      raise exception 'reveal_reason_required' using errcode = 'P0001';
    end if;

    if p_request_id is not null then
      perform pg_advisory_xact_lock(hashtextextended(p_request_id::text, 0));
    end if;

    if p_request_id is null or not exists (
      select 1
      from public.portal_audit_log
      where request_id = p_request_id
        and action = 'approval.contact_revealed'
    ) then
      perform public.portal_audit_write(
        'approval.contact_revealed',
        'profile',
        p_profile_id::text,
        null,
        jsonb_build_object('contact_revealed', true),
        p_request_id,
        v_reason
      );
    end if;

    v_phone := v_profile.phone_e164;
  else
    v_phone := public.portal_mask_phone(v_profile.phone_e164);
  end if;

  select coalesce(
           jsonb_agg(to_jsonb(r) order by r.submitted_at desc, r.id desc),
           '[]'::jsonb
         )
    into v_requests
  from (
    select
      r.id,
      r.profile_id,
      r.pharmacy_id,
      ph.name as pharmacy_name,
      r.status::text as status,
      r.source,
      r.evidence_url,
      r.note,
      r.submitted_at,
      r.reviewed_by,
      r.reviewed_at,
      r.review_note
    from public.pharmacist_verification_requests r
    left join public.pharmacies ph on ph.id = r.pharmacy_id
    where r.profile_id = p_profile_id
  ) r;

  select coalesce(
           jsonb_agg(to_jsonb(a) order by a.occurred_at desc, a.id desc),
           '[]'::jsonb
         )
    into v_audit
  from (
    select
      a.id,
      a.occurred_at,
      a.actor_id,
      a.actor_name,
      a.actor_role,
      a.action,
      a.entity_type,
      a.entity_id,
      a.before,
      a.after,
      a.note,
      a.outcome
    from public.portal_audit_log a
    where a.entity_type = 'profile'
      and a.entity_id = p_profile_id::text
    order by a.occurred_at desc, a.id desc
    limit 50
  ) a;

  return jsonb_build_object(
    'profile', jsonb_build_object(
      'id', v_profile.id,
      'display_name', v_profile.display_name,
      'phone', v_phone,
      'phone_masked', public.portal_mask_phone(v_profile.phone_e164),
      'role', v_profile.role,
      'role_confirmed_at', v_profile.role_confirmed_at,
      'pharmacy_id', v_profile.pharmacy_id,
      'pharmacy_verified', v_profile.pharmacy_verified,
      'pharmacy_verified_at', v_profile.pharmacy_verified_at,
      'created_at', v_profile.created_at,
      'updated_at', v_profile.updated_at
    ),
    'requests', v_requests,
    'audit', v_audit
  );
end;
$$;

-- Approval decisions -------------------------------------------------------

create or replace function public.portal_approval_decide(
  p_profile_id uuid,
  p_decision text,
  p_pharmacy_id text,
  p_note text,
  p_request_id uuid,
  p_expected_updated_at timestamptz default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_decision        text := lower(trim(coalesce(p_decision, '')));
  v_action          text;
  v_profile         public.profiles;
  v_request         public.pharmacist_verification_requests;
  v_actor_pharmacy  text;
  v_existing        public.portal_audit_log;
  v_request_id      uuid;
  v_old_status      public.verification_request_status;
  v_old_pharmacy_id text;
  v_before          jsonb;
  v_outcome         jsonb;
  v_now             timestamptz := now();
  v_note            text := nullif(trim(coalesce(p_note, '')), '');
begin
  perform public.portal_require_permission('approvals.decide');

  if v_decision not in ('approve', 'reject', 'needs_info') then
    raise exception 'invalid_decision' using errcode = 'P0001';
  end if;

  v_action := case v_decision
    when 'approve' then 'approval.approved'
    when 'reject' then 'approval.rejected'
    else 'approval.info_requested'
  end;

  if p_request_id is not null then
    perform pg_advisory_xact_lock(hashtextextended(p_request_id::text, 0));
    select * into v_existing
    from public.portal_audit_log
    where request_id = p_request_id
      and action = v_action
    limit 1;
    if found then
      return coalesce(v_existing.after, '{}'::jsonb);
    end if;
  end if;

  if p_profile_id = auth.uid() then
    raise exception 'self_decision_denied' using errcode = '42501';
  end if;

  select pharmacy_id into v_actor_pharmacy
  from public.profiles
  where id = auth.uid();

  if v_actor_pharmacy is not null then
    raise exception 'operator_bound_to_pharmacy' using errcode = '42501';
  end if;

  select * into v_profile
  from public.profiles
  where id = p_profile_id
  for update;

  if not found then
    raise exception 'profile_not_found' using errcode = 'P0002';
  end if;

  if v_profile.role <> 'pharmacist' or v_profile.role_confirmed_at is null then
    raise exception 'role_not_claimed' using errcode = 'P0001';
  end if;

  if v_decision = 'approve' then
    if p_pharmacy_id is null or trim(p_pharmacy_id) = '' then
      raise exception 'pharmacy_required' using errcode = 'P0001';
    end if;
    if not exists (
      select 1 from public.pharmacies where id = p_pharmacy_id
    ) then
      raise exception 'pharmacy_not_found' using errcode = 'P0002';
    end if;
    if v_profile.pharmacy_verified
       and v_profile.pharmacy_id is distinct from p_pharmacy_id then
      raise exception 'already_verified_elsewhere' using errcode = 'P0001';
    end if;
  elsif v_note is null then
    raise exception 'review_note_required' using errcode = 'P0001';
  end if;

  select * into v_request
  from public.pharmacist_verification_requests
  where profile_id = p_profile_id
    and status in ('pending', 'needs_info')
  for update;

  if found then
    if p_expected_updated_at is not null
       and v_request.updated_at <> p_expected_updated_at then
      raise exception 'stale_row' using errcode = 'P0001';
    end if;

    v_old_status := v_request.status;
    v_old_pharmacy_id := v_request.pharmacy_id;

    update public.pharmacist_verification_requests
       set status = case v_decision
                      when 'approve' then 'approved'::public.verification_request_status
                      when 'reject' then 'rejected'::public.verification_request_status
                      else 'needs_info'::public.verification_request_status
                    end,
           pharmacy_id = case
                           when v_decision = 'approve' then p_pharmacy_id
                           else pharmacy_id
                         end,
           reviewed_by = auth.uid(),
           reviewed_at = v_now,
           review_note = v_note,
           updated_at = v_now
     where id = v_request.id
     returning * into v_request;

    v_request_id := v_request.id;
  else
    -- A profile that already has request history but no open request is not a
    -- legacy row; another reviewer has already decided it.
    if exists (
      select 1
      from public.pharmacist_verification_requests
      where profile_id = p_profile_id
    ) or v_profile.pharmacy_verified then
      raise exception 'stale_request' using errcode = 'P0001';
    end if;

    if p_expected_updated_at is not null
       and v_profile.updated_at <> p_expected_updated_at then
      raise exception 'stale_row' using errcode = 'P0001';
    end if;

    v_old_status := null;
    v_old_pharmacy_id := null;

    insert into public.pharmacist_verification_requests
      (profile_id, pharmacy_id, status, source, submitted_at,
       reviewed_by, reviewed_at, review_note)
    values
      (p_profile_id,
       case when v_decision = 'approve' then p_pharmacy_id else null end,
       case v_decision
         when 'approve' then 'approved'::public.verification_request_status
         when 'reject' then 'rejected'::public.verification_request_status
         else 'needs_info'::public.verification_request_status
       end,
       'legacy',
       coalesce(v_profile.role_confirmed_at, v_now),
       auth.uid(),
       v_now,
       v_note)
    returning * into v_request;

    v_request_id := v_request.id;
  end if;

  v_before := jsonb_build_object(
    'profile_id', v_profile.id,
    'role', v_profile.role,
    'pharmacy_id', v_profile.pharmacy_id,
    'pharmacy_verified', v_profile.pharmacy_verified,
    'request_id', v_request_id,
    'request_status', v_old_status,
    'request_pharmacy_id', v_old_pharmacy_id
  );

  if v_decision = 'approve' then
    update public.profiles
       set pharmacy_id = p_pharmacy_id,
           pharmacy_verified = true,
           pharmacy_verified_at = v_now,
           pharmacy_verified_by = auth.uid()
     where id = p_profile_id
     returning * into v_profile;
  end if;

  v_outcome := jsonb_build_object(
    'profile_id', p_profile_id,
    'decision', v_decision,
    'status', v_request.status,
    'pharmacy_id', v_request.pharmacy_id,
    'request_id', v_request_id,
    'reviewed_at', v_request.reviewed_at,
    'updated_at', v_request.updated_at
  );

  perform public.portal_audit_write(
    v_action,
    'profile',
    p_profile_id::text,
    v_before,
    v_outcome,
    p_request_id,
    v_note
  );

  return v_outcome;
end;
$$;

create or replace function public.portal_approval_request_info(
  p_profile_id uuid,
  p_note text,
  p_request_id uuid
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  perform public.portal_approval_decide(
    p_profile_id,
    'needs_info',
    null,
    p_note,
    p_request_id
  );
end;
$$;

-- Function grants ----------------------------------------------------------

revoke all on function public.portal_mask_phone(text) from public;
revoke all on function public.portal_approvals_queue(text, text, int, int) from public;
revoke all on function public.portal_approval_detail(uuid, text, uuid) from public;
revoke all on function public.portal_approval_decide(uuid, text, text, text,
                                                      uuid, timestamptz) from public;
revoke all on function public.portal_approval_request_info(uuid, text, uuid)
  from public;

revoke execute on function public.portal_mask_phone(text)
  from anon, authenticated;
revoke execute on function public.portal_approvals_queue(text, text, int, int)
  from anon, authenticated;
revoke execute on function public.portal_approval_detail(uuid, text, uuid)
  from anon, authenticated;
revoke execute on function public.portal_approval_decide(uuid, text, text, text,
  uuid, timestamptz) from anon, authenticated;
revoke execute on function public.portal_approval_request_info(uuid, text, uuid)
  from anon, authenticated;

grant execute on function public.portal_approvals_queue(text, text, int, int)
  to authenticated;
grant execute on function public.portal_approval_detail(uuid, text, uuid)
  to authenticated;
grant execute on function public.portal_approval_decide(uuid, text, text, text,
  uuid, timestamptz) to authenticated;
grant execute on function public.portal_approval_request_info(uuid, text, uuid)
  to authenticated;
