-- 0016_portal_roles_audit.sql
create type public.portal_role as enum
  ('owner', 'admin', 'reviewer', 'curator', 'analyst');

create table public.portal_users (
  id           uuid primary key references auth.users(id) on delete cascade,
  role         public.portal_role not null,
  display_name text not null check (char_length(display_name) between 1 and 120),
  is_active    boolean not null default true,
  mfa_enrolled boolean not null default false,
  created_by   uuid references auth.users(id) on delete set null,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  last_seen_at timestamptz
);

create table public.portal_role_permissions (
  role       public.portal_role not null,
  permission text not null,
  primary key (role, permission)
);

create table public.portal_settings (
  key        text primary key,
  value      jsonb not null,
  updated_by uuid references auth.users(id) on delete set null,
  updated_at timestamptz not null default now()
);

create table public.portal_audit_log (
  id          bigint generated always as identity primary key,
  occurred_at timestamptz not null default now(),
  actor_id    uuid references auth.users(id) on delete set null,
  actor_name  text,
  actor_role  public.portal_role,
  action      text not null,
  entity_type text not null,
  entity_id   text,
  before      jsonb,
  after       jsonb,
  request_id  uuid,
  note        text,
  outcome     text not null default 'success'
                check (outcome in ('success', 'failure'))
);

create unique index portal_audit_request_once
  on public.portal_audit_log (request_id, action)
  where request_id is not null;

create index portal_audit_occurred_idx
  on public.portal_audit_log (occurred_at desc);

create index portal_audit_actor_idx
  on public.portal_audit_log (actor_id, occurred_at desc);

create index portal_audit_entity_idx
  on public.portal_audit_log (entity_type, entity_id, occurred_at desc);

create index portal_audit_action_idx
  on public.portal_audit_log (action, occurred_at desc);

-- All portal tables are function-only. No direct client grants; RLS is enabled
-- with no policies as a deny-by-default backstop.
alter table public.portal_users enable row level security;
alter table public.portal_role_permissions enable row level security;
alter table public.portal_settings enable row level security;
alter table public.portal_audit_log enable row level security;

revoke all on public.portal_users from anon, authenticated;
revoke all on public.portal_role_permissions from anon, authenticated;
revoke all on public.portal_settings from anon, authenticated;
revoke all on public.portal_audit_log from anon, authenticated;

-- Permission helpers -------------------------------------------------------

create or replace function public.portal_has_permission(p_permission text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce((
    select true
    from public.portal_users u
    join public.portal_role_permissions rp on rp.role = u.role
    where u.id = auth.uid()
      and u.is_active
      and rp.permission = p_permission
    limit 1
  ), false);
$$;

create or replace function public.portal_require_permission(p_permission text)
returns void
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_aal text;
begin
  if auth.uid() is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;

  v_aal := coalesce(
    nullif(current_setting('request.jwt.claim.aal', true), ''),
    (nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'aal'),
    ''
  );
  if v_aal <> 'aal2' then
    raise exception 'mfa_required' using errcode = '42501';
  end if;

  if not public.portal_has_permission(p_permission) then
    raise exception 'permission_denied' using errcode = '42501';
  end if;
end;
$$;

-- Audit helpers ------------------------------------------------------------

create or replace function public.portal_audit_guard()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_role text;
begin
  v_role := coalesce(
    nullif(current_setting('request.jwt.claim.role', true), ''),
    (nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'role'),
    ''
  );
  if v_role = 'service_role' then
    if tg_op = 'DELETE' then
      return old;
    end if;
    return new;
  end if;
  raise exception 'audit_log_append_only' using errcode = '42501';
end;
$$;

create trigger portal_audit_no_update
  before update on public.portal_audit_log
  for each row execute function public.portal_audit_guard();

create trigger portal_audit_no_delete
  before delete on public.portal_audit_log
  for each row execute function public.portal_audit_guard();

create or replace function public.portal_audit_write(
  p_action text,
  p_entity_type text,
  p_entity_id text,
  p_before jsonb,
  p_after jsonb,
  p_request_id uuid,
  p_note text,
  p_outcome text default 'success'
)
returns bigint
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id bigint;
  v_name text;
  v_role public.portal_role;
begin
  if p_outcome not in ('success', 'failure') then
    raise exception 'invalid_outcome' using errcode = 'P0001';
  end if;

  select display_name, role
    into v_name, v_role
    from public.portal_users
   where id = auth.uid();

  insert into public.portal_audit_log
    (actor_id, actor_name, actor_role, action, entity_type, entity_id,
     before, after, request_id, note, outcome)
  values
    (auth.uid(), v_name, v_role, p_action, p_entity_type, p_entity_id,
     p_before, p_after, p_request_id, p_note, p_outcome)
  returning id into v_id;

  return v_id;
end;
$$;

create or replace function public.portal_audit_search(
  p_actor_id uuid,
  p_action text,
  p_entity_type text,
  p_entity_id text,
  p_from timestamptz,
  p_to timestamptz,
  p_before_occurred_at timestamptz,
  p_before_id bigint,
  p_limit int
)
returns setof public.portal_audit_log
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  perform public.portal_require_permission('audit.read');

  return query
    select *
    from public.portal_audit_log a
    where (p_actor_id is null or a.actor_id = p_actor_id)
      and (p_action is null or a.action = p_action)
      and (p_entity_type is null or a.entity_type = p_entity_type)
      and (p_entity_id is null or a.entity_id = p_entity_id)
      and (p_from is null or a.occurred_at >= p_from)
      and (p_to is null or a.occurred_at < p_to)
      and (
        p_before_occurred_at is null
        or a.occurred_at < p_before_occurred_at
        or (a.occurred_at = p_before_occurred_at
            and a.id < coalesce(p_before_id, 9223372036854775807))
      )
    order by a.occurred_at desc, a.id desc
    limit least(greatest(coalesce(p_limit, 50), 1), 200);
end;
$$;

create or replace function public.portal_audit_detail(p_id bigint)
returns public.portal_audit_log
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_row public.portal_audit_log;
begin
  perform public.portal_require_permission('audit.read');

  select * into v_row
  from public.portal_audit_log
  where id = p_id;

  if not found then
    raise exception 'not_found' using errcode = 'P0002';
  end if;
  return v_row;
end;
$$;

-- Settings -----------------------------------------------------------------

create or replace function public.portal_settings_get(p_key text)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_value      jsonb;
  v_updated_at timestamptz;
begin
  perform public.portal_require_permission('settings.read');

  select value, updated_at
    into v_value, v_updated_at
  from public.portal_settings
  where key = p_key;

  if not found then
    raise exception 'unknown_setting' using errcode = 'P0001';
  end if;

  return jsonb_build_object(
    'key', p_key,
    'value', v_value,
    'updated_at', v_updated_at
  );
end;
$$;

create or replace function public.portal_settings_set(
  p_key text,
  p_value jsonb,
  p_request_id uuid,
  p_expected_updated_at timestamptz default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_old public.portal_settings;
  v_num numeric;
  v_existing public.portal_audit_log;
  v_action constant text := 'settings.updated';
begin
  perform public.portal_require_permission('settings.write');

  if p_key not in ('dashboard.min_group_size', 'export.retention_days',
                   'audit.retention_days') then
    raise exception 'unknown_setting' using errcode = 'P0001';
  end if;

  if jsonb_typeof(p_value) <> 'number' then
    raise exception 'invalid_setting_value' using errcode = 'P0001';
  end if;
  v_num := (p_value #>> '{}')::numeric;
  if v_num <> trunc(v_num) then
    raise exception 'invalid_setting_value' using errcode = 'P0001';
  end if;

  if p_key = 'dashboard.min_group_size' and v_num < 10 then
    raise exception 'min_group_size_too_small' using errcode = 'P0001';
  elsif p_key = 'export.retention_days' and v_num < 7 then
    raise exception 'export_retention_too_short' using errcode = 'P0001';
  elsif p_key = 'audit.retention_days' and v_num < 365 then
    raise exception 'audit_retention_too_short' using errcode = 'P0001';
  end if;

  if p_request_id is not null then
    perform pg_advisory_xact_lock(hashtextextended(p_request_id::text, 0));
    select * into v_existing
    from public.portal_audit_log
    where request_id = p_request_id and action = v_action
    limit 1;
    if found then
      return;
    end if;
  end if;

  select * into v_old
  from public.portal_settings
  where key = p_key
  for update;

  if not found then
    raise exception 'unknown_setting' using errcode = 'P0001';
  end if;

  if p_expected_updated_at is not null
     and v_old.updated_at <> p_expected_updated_at then
    raise exception 'stale_row' using errcode = 'P0001';
  end if;

  if p_key = 'dashboard.min_group_size'
     and v_num < (v_old.value #>> '{}')::numeric then
    raise exception 'min_group_size_cannot_decrease' using errcode = 'P0001';
  end if;

  update public.portal_settings
     set value = p_value,
         updated_by = auth.uid(),
         updated_at = now()
   where key = p_key;

  perform public.portal_audit_write(
    v_action,
    'portal_setting',
    p_key,
    jsonb_build_object('value', v_old.value),
    jsonb_build_object('value', p_value),
    p_request_id,
    null
  );
end;
$$;

-- Portal users -------------------------------------------------------------

create or replace function public.portal_me()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user public.portal_users;
  v_permissions jsonb;
begin
  perform public.portal_require_permission('portal.access');

  select * into v_user
  from public.portal_users
  where id = auth.uid();

  if not found then
    raise exception 'portal_user_not_found' using errcode = 'P0002';
  end if;

  update public.portal_users
     set last_seen_at = now()
   where id = auth.uid()
     and (last_seen_at is null or last_seen_at < now() - interval '1 hour');

  select coalesce(jsonb_agg(permission order by permission), '[]'::jsonb)
    into v_permissions
    from public.portal_role_permissions
   where role = v_user.role;

  return jsonb_build_object(
    'id', v_user.id,
    'display_name', v_user.display_name,
    'role', v_user.role,
    'is_active', v_user.is_active,
    'mfa_enrolled', v_user.mfa_enrolled,
    'permissions', v_permissions
  );
end;
$$;

create or replace function public.portal_user_list(p_limit int, p_offset int)
returns table (
  id uuid,
  display_name text,
  role public.portal_role,
  is_active boolean,
  mfa_enrolled boolean,
  last_seen_at timestamptz
)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  perform public.portal_require_permission('portal_users.read');

  return query
    select u.id, u.display_name, u.role, u.is_active, u.mfa_enrolled,
           u.last_seen_at
    from public.portal_users u
    order by u.display_name, u.id
    limit least(greatest(coalesce(p_limit, 50), 1), 200)
    offset greatest(coalesce(p_offset, 0), 0);
end;
$$;

create or replace function public.portal_user_set_role(
  p_user_id uuid,
  p_role public.portal_role,
  p_request_id uuid,
  p_expected_updated_at timestamptz default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_target public.portal_users;
  v_existing public.portal_audit_log;
  v_action constant text := 'portal_user.role_changed';
begin
  perform public.portal_require_permission('portal_users.manage');

  if (p_role = 'owner') and not public.portal_has_permission('portal_users.manage_owners') then
    raise exception 'owner_management_denied' using errcode = '42501';
  end if;

  if p_request_id is not null then
    perform pg_advisory_xact_lock(hashtextextended(p_request_id::text, 0));
    select * into v_existing
    from public.portal_audit_log
    where request_id = p_request_id and action = v_action
    limit 1;
    if found then
      return;
    end if;
  end if;

  select * into v_target
  from public.portal_users
  where id = p_user_id
  for update;

  if not found then
    raise exception 'portal_user_not_found' using errcode = 'P0002';
  end if;

  if p_expected_updated_at is not null
     and v_target.updated_at <> p_expected_updated_at then
    raise exception 'stale_row' using errcode = 'P0001';
  end if;

  if v_target.role = 'owner' and p_role <> 'owner' and v_target.is_active then
    if not public.portal_has_permission('portal_users.manage_owners') then
      raise exception 'owner_management_denied' using errcode = '42501';
    end if;
    if not exists (
      select 1 from public.portal_users
      where role = 'owner' and is_active and id <> p_user_id
    ) then
      raise exception 'last_owner' using errcode = 'P0001';
    end if;
  end if;

  update public.portal_users
     set role = p_role,
         updated_at = now()
   where id = p_user_id;

  perform public.portal_audit_write(
    v_action,
    'portal_user',
    p_user_id::text,
    jsonb_build_object('role', v_target.role),
    jsonb_build_object('role', p_role),
    p_request_id,
    null
  );
end;
$$;

create or replace function public.portal_user_set_active(
  p_user_id uuid,
  p_active boolean,
  p_request_id uuid,
  p_expected_updated_at timestamptz default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_target public.portal_users;
  v_existing public.portal_audit_log;
  v_action text;
begin
  perform public.portal_require_permission('portal_users.manage');

  v_action := case when p_active
    then 'portal_user.reactivated'
    else 'portal_user.deactivated'
  end;

  if p_request_id is not null then
    perform pg_advisory_xact_lock(hashtextextended(p_request_id::text, 0));
    select * into v_existing
    from public.portal_audit_log
    where request_id = p_request_id and action = v_action
    limit 1;
    if found then
      return;
    end if;
  end if;

  select * into v_target
  from public.portal_users
  where id = p_user_id
  for update;

  if not found then
    raise exception 'portal_user_not_found' using errcode = 'P0002';
  end if;

  if p_expected_updated_at is not null
     and v_target.updated_at <> p_expected_updated_at then
    raise exception 'stale_row' using errcode = 'P0001';
  end if;

  if not p_active and p_user_id = auth.uid() then
    raise exception 'cannot_deactivate_self' using errcode = 'P0001';
  end if;

  if v_target.role = 'owner' and v_target.is_active <> p_active
     and not public.portal_has_permission('portal_users.manage_owners') then
    raise exception 'owner_management_denied' using errcode = '42501';
  end if;

  if not p_active and v_target.role = 'owner' and v_target.is_active then
    if not exists (
      select 1 from public.portal_users
      where role = 'owner' and is_active and id <> p_user_id
    ) then
      raise exception 'last_owner' using errcode = 'P0001';
    end if;
  end if;

  update public.portal_users
     set is_active = p_active,
         updated_at = now()
   where id = p_user_id;

  perform public.portal_audit_write(
    v_action,
    'portal_user',
    p_user_id::text,
    jsonb_build_object('is_active', v_target.is_active),
    jsonb_build_object('is_active', p_active),
    p_request_id,
    null
  );
end;
$$;

-- Seeds --------------------------------------------------------------------

insert into public.portal_role_permissions (role, permission) values
  ('owner', 'portal.access'),
  ('owner', 'portal_users.read'),
  ('owner', 'portal_users.manage'),
  ('owner', 'portal_users.manage_owners'),
  ('owner', 'approvals.read'),
  ('owner', 'approvals.decide'),
  ('owner', 'approvals.reveal_contact'),
  ('owner', 'directory.read'),
  ('owner', 'directory.write'),
  ('owner', 'directory.verify'),
  ('owner', 'catalogue.read'),
  ('owner', 'catalogue.triage'),
  ('owner', 'rx.read'),
  ('owner', 'rx.propose'),
  ('owner', 'rx.review'),
  ('owner', 'rx.publish'),
  ('owner', 'equivalence.read'),
  ('owner', 'equivalence.propose'),
  ('owner', 'equivalence.review'),
  ('owner', 'equivalence.publish'),
  ('owner', 'dashboard.read'),
  ('owner', 'export.request'),
  ('owner', 'export.download'),
  ('owner', 'export.audit'),
  ('owner', 'audit.read'),
  ('owner', 'settings.read'),
  ('owner', 'settings.write'),
  ('admin', 'portal.access'),
  ('admin', 'portal_users.read'),
  ('admin', 'portal_users.manage'),
  ('admin', 'approvals.read'),
  ('admin', 'approvals.decide'),
  ('admin', 'approvals.reveal_contact'),
  ('admin', 'directory.read'),
  ('admin', 'directory.write'),
  ('admin', 'directory.verify'),
  ('admin', 'catalogue.read'),
  ('admin', 'catalogue.triage'),
  ('admin', 'rx.read'),
  ('admin', 'rx.propose'),
  ('admin', 'rx.review'),
  ('admin', 'rx.publish'),
  ('admin', 'equivalence.read'),
  ('admin', 'equivalence.propose'),
  ('admin', 'equivalence.review'),
  ('admin', 'equivalence.publish'),
  ('admin', 'dashboard.read'),
  ('admin', 'export.request'),
  ('admin', 'export.download'),
  ('admin', 'export.audit'),
  ('admin', 'audit.read'),
  ('admin', 'settings.read'),
  ('reviewer', 'portal.access'),
  ('reviewer', 'approvals.read'),
  ('reviewer', 'approvals.decide'),
  ('reviewer', 'approvals.reveal_contact'),
  ('reviewer', 'directory.read'),
  ('reviewer', 'catalogue.read'),
  ('reviewer', 'rx.read'),
  ('reviewer', 'rx.propose'),
  ('reviewer', 'rx.review'),
  ('reviewer', 'equivalence.read'),
  ('reviewer', 'equivalence.propose'),
  ('reviewer', 'equivalence.review'),
  ('reviewer', 'dashboard.read'),
  ('curator', 'portal.access'),
  ('curator', 'approvals.read'),
  ('curator', 'directory.read'),
  ('curator', 'catalogue.read'),
  ('curator', 'catalogue.triage'),
  ('curator', 'rx.read'),
  ('curator', 'rx.propose'),
  ('curator', 'equivalence.read'),
  ('curator', 'equivalence.propose'),
  ('curator', 'dashboard.read'),
  ('analyst', 'portal.access'),
  ('analyst', 'directory.read'),
  ('analyst', 'catalogue.read'),
  ('analyst', 'dashboard.read'),
  ('analyst', 'export.request'),
  ('analyst', 'export.download')
on conflict do nothing;

insert into public.portal_settings (key, value) values
  ('dashboard.min_group_size', '10'::jsonb),
  ('export.retention_days', '7'::jsonb),
  ('audit.retention_days', '365'::jsonb)
on conflict (key) do nothing;

-- Function grants ----------------------------------------------------------

revoke all on function public.portal_has_permission(text) from public;
revoke all on function public.portal_require_permission(text) from public;
revoke all on function public.portal_audit_guard() from public;
revoke all on function public.portal_audit_write(text, text, text, jsonb, jsonb,
                                                 uuid, text, text) from public;
revoke all on function public.portal_audit_search(uuid, text, text, text,
                                                   timestamptz, timestamptz,
                                                   timestamptz, bigint, int) from public;
revoke all on function public.portal_audit_detail(bigint) from public;
revoke all on function public.portal_settings_get(text) from public;
revoke all on function public.portal_settings_set(text, jsonb, uuid,
                                                   timestamptz) from public;
revoke all on function public.portal_me() from public;
revoke all on function public.portal_user_list(int, int) from public;
revoke all on function public.portal_user_set_role(uuid, public.portal_role,
                                                    uuid, timestamptz) from public;
revoke all on function public.portal_user_set_active(uuid, boolean, uuid,
                                                      timestamptz) from public;

revoke execute on function public.portal_has_permission(text)
  from anon, authenticated;
revoke execute on function public.portal_require_permission(text)
  from anon, authenticated;
revoke execute on function public.portal_audit_guard()
  from anon, authenticated;
revoke execute on function public.portal_audit_write(text, text, text, jsonb,
  jsonb, uuid, text, text) from anon, authenticated;
revoke execute on function public.portal_audit_search(uuid, text, text, text,
  timestamptz, timestamptz, timestamptz, bigint, int) from anon, authenticated;
revoke execute on function public.portal_audit_detail(bigint)
  from anon, authenticated;
revoke execute on function public.portal_settings_get(text)
  from anon, authenticated;
revoke execute on function public.portal_settings_set(text, jsonb, uuid,
  timestamptz) from anon, authenticated;
revoke execute on function public.portal_me()
  from anon, authenticated;
revoke execute on function public.portal_user_list(int, int)
  from anon, authenticated;
revoke execute on function public.portal_user_set_role(uuid, public.portal_role,
  uuid, timestamptz) from anon, authenticated;
revoke execute on function public.portal_user_set_active(uuid, boolean, uuid,
  timestamptz) from anon, authenticated;

grant execute on function public.portal_has_permission(text) to authenticated;
grant execute on function public.portal_require_permission(text) to authenticated;
grant execute on function public.portal_audit_search(uuid, text, text, text,
  timestamptz, timestamptz, timestamptz, bigint, int) to authenticated;
grant execute on function public.portal_audit_detail(bigint) to authenticated;
grant execute on function public.portal_settings_get(text) to authenticated;
grant execute on function public.portal_settings_set(text, jsonb, uuid,
  timestamptz) to authenticated;
grant execute on function public.portal_me() to authenticated;
grant execute on function public.portal_user_list(int, int) to authenticated;
grant execute on function public.portal_user_set_role(uuid, public.portal_role,
  uuid, timestamptz) to authenticated;
grant execute on function public.portal_user_set_active(uuid, boolean, uuid,
  timestamptz) to authenticated;
