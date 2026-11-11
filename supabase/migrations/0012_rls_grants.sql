-- 0012_rls_grants.sql
create or replace function public.jwt_role()
returns text
language sql
stable
as $$
  select case
    when nullif(current_setting('request.jwt.claim.role', true), '') is not null
      then current_setting('request.jwt.claim.role', true)
    when nullif(current_setting('request.jwt.claims', true), '') is not null
      then (current_setting('request.jwt.claims', true)::jsonb ->> 'role')
    else 'anon'
  end;
$$;

create or replace function public.is_verified_pharmacist()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce((
    select role = 'pharmacist'
       and pharmacy_verified
       and pharmacy_id is not null
    from public.profiles
    where id = auth.uid()
  ), false);
$$;

create or replace function public.owns_pharmacy(p_pharmacy_id text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce((
    select pharmacy_id = p_pharmacy_id
       and pharmacy_verified
    from public.profiles
    where id = auth.uid()
  ), false);
$$;

-- Profiles: own row only; only display_name is client-writable.
alter table public.profiles enable row level security;

create policy profiles_select_own
  on public.profiles for select to authenticated
  using (id = auth.uid());

create policy profiles_update_own
  on public.profiles for update to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

-- Pharmacies: public read; writes are operator/service-role only.
alter table public.pharmacies enable row level security;

create policy pharmacies_read_all
  on public.pharmacies for select to anon, authenticated
  using (true);

-- Opening hours: public read; only the bound, verified pharmacy writes.
alter table public.pharmacy_hours enable row level security;

create policy pharmacy_hours_read_all
  on public.pharmacy_hours for select to anon, authenticated
  using (true);

create policy pharmacy_hours_insert_own
  on public.pharmacy_hours for insert to authenticated
  with check (public.owns_pharmacy(pharmacy_id));

create policy pharmacy_hours_update_own
  on public.pharmacy_hours for update to authenticated
  using (public.owns_pharmacy(pharmacy_id))
  with check (public.owns_pharmacy(pharmacy_id));

create policy pharmacy_hours_delete_own
  on public.pharmacy_hours for delete to authenticated
  using (public.owns_pharmacy(pharmacy_id));

-- Stock: public read of the safe columns; only the bound pharmacist inserts.
alter table public.pharmacy_stock_updates enable row level security;

create policy stock_updates_read_all
  on public.pharmacy_stock_updates for select to anon, authenticated
  using (true);

create policy stock_updates_insert_own_pharmacy
  on public.pharmacy_stock_updates for insert to authenticated
  with check (
    public.owns_pharmacy(pharmacy_id)
    and source = 'pharmacist'
    and confirmed_by_pharmacist = true
    and created_by = auth.uid()
  );

-- No update/delete policy: stock history is append-only for clients.

-- Disputes: any signed-in patient can insert; only the bound pharmacy can read.
alter table public.pharmacy_disputes enable row level security;

create policy disputes_insert_authenticated
  on public.pharmacy_disputes for insert to authenticated
  with check (resolved_at is null);

create policy disputes_select_own_pharmacy
  on public.pharmacy_disputes for select to authenticated
  using (public.owns_pharmacy(pharmacy_id));

-- No update/delete policy: the confirmed-update trigger resolves disputes.

-- Alert subscriptions: own rows.
alter table public.alert_subscriptions enable row level security;

create policy alert_subscriptions_select_own
  on public.alert_subscriptions for select to authenticated
  using (user_id = auth.uid());

create policy alert_subscriptions_insert_own
  on public.alert_subscriptions for insert to authenticated
  with check (user_id = auth.uid());

create policy alert_subscriptions_update_own
  on public.alert_subscriptions for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

create policy alert_subscriptions_delete_own
  on public.alert_subscriptions for delete to authenticated
  using (user_id = auth.uid());

-- Alert events: own rows. Phase 2a allows the client to insert its own events;
-- drop the insert policy when Phase 2b moves matching to the Edge Function.
alter table public.alert_events enable row level security;

create policy alert_events_select_own
  on public.alert_events for select to authenticated
  using (user_id = auth.uid());

create policy alert_events_insert_own_phase_2a
  on public.alert_events for insert to authenticated
  with check (user_id = auth.uid());

create policy alert_events_update_own
  on public.alert_events for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

create policy alert_events_delete_own
  on public.alert_events for delete to authenticated
  using (user_id = auth.uid());

-- Push tokens: own rows.
alter table public.push_tokens enable row level security;

create policy push_tokens_select_own
  on public.push_tokens for select to authenticated
  using (user_id = auth.uid());

create policy push_tokens_insert_own
  on public.push_tokens for insert to authenticated
  with check (user_id = auth.uid());

create policy push_tokens_update_own
  on public.push_tokens for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

create policy push_tokens_delete_own
  on public.push_tokens for delete to authenticated
  using (user_id = auth.uid());

-- Saved lists: own rows.
alter table public.saved_medicines enable row level security;

create policy saved_medicines_all_own
  on public.saved_medicines for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

alter table public.saved_pharmacies enable row level security;

create policy saved_pharmacies_all_own
  on public.saved_pharmacies for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- Verified barcode mappings: public read; bound pharmacy writes (future).
alter table public.pharmacy_barcode_links enable row level security;

create policy barcode_links_read_verified
  on public.pharmacy_barcode_links for select to anon, authenticated
  using (verified_at is not null);

create policy barcode_links_insert_own_pharmacy
  on public.pharmacy_barcode_links for insert to authenticated
  with check (
    public.owns_pharmacy(pharmacy_id)
    and (verified_by is null or verified_by = auth.uid())
  );

create policy barcode_links_update_own_pharmacy
  on public.pharmacy_barcode_links for update to authenticated
  using (public.owns_pharmacy(pharmacy_id))
  with check (
    public.owns_pharmacy(pharmacy_id)
    and (verified_by is null or verified_by = auth.uid())
  );

create policy barcode_links_delete_own_pharmacy
  on public.pharmacy_barcode_links for delete to authenticated
  using (public.owns_pharmacy(pharmacy_id));
