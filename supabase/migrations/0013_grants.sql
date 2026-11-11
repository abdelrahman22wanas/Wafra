-- 0013_grants.sql
grant usage on schema public to anon, authenticated;

revoke all on public.profiles from anon, authenticated;
grant select on public.profiles to authenticated;
grant update (display_name) on public.profiles to authenticated;

revoke all on public.pharmacies from anon, authenticated;
grant select on public.pharmacies to anon, authenticated;

revoke all on public.pharmacy_hours from anon, authenticated;
grant select on public.pharmacy_hours to anon, authenticated;
grant insert (pharmacy_id, days, night_duty) on public.pharmacy_hours to authenticated;
grant update (days, night_duty) on public.pharmacy_hours to authenticated;
grant delete on public.pharmacy_hours to authenticated;

revoke all on public.pharmacy_stock_updates from anon, authenticated;
grant select (id, pharmacy_id, medicine_id, status, source,
              confirmed_by_pharmacist, reported_at, received_at)
  on public.pharmacy_stock_updates to anon, authenticated;
grant insert (client_update_id, pharmacy_id, medicine_id, status, source,
              confirmed_by_pharmacist, reported_at)
  on public.pharmacy_stock_updates to authenticated;

revoke all on public.pharmacy_disputes from anon, authenticated;
grant insert (client_dispute_id, pharmacy_id, medicine_id, reason, note,
              reporter_id, reported_at)
  on public.pharmacy_disputes to authenticated;
grant select (id, pharmacy_id, medicine_id, reason, note,
              reported_at, resolved_at)
  on public.pharmacy_disputes to authenticated;

revoke all on public.alert_subscriptions from anon, authenticated;
grant select, insert, update, delete on public.alert_subscriptions to authenticated;

revoke all on public.alert_events from anon, authenticated;
grant select, insert, update, delete on public.alert_events to authenticated;

revoke all on public.push_tokens from anon, authenticated;
grant select, insert, update, delete on public.push_tokens to authenticated;

revoke all on public.saved_medicines from anon, authenticated;
grant select, insert, delete on public.saved_medicines to authenticated;

revoke all on public.saved_pharmacies from anon, authenticated;
grant select, insert, delete on public.saved_pharmacies to authenticated;

revoke all on public.pharmacy_barcode_links from anon, authenticated;
grant select on public.pharmacy_barcode_links to anon, authenticated;
grant insert, update, delete on public.pharmacy_barcode_links to authenticated;

-- Read functions: public stock queries, no direct table access needed.
revoke execute on function public.stock_candidates(text) from public;
revoke execute on function public.pharmacy_stock_listing(text, int) from public;
grant execute on function public.stock_candidates(text) to anon, authenticated;
grant execute on function public.pharmacy_stock_listing(text, int) to anon, authenticated;

-- Role selection: signed-in users only.
revoke execute on function public.claim_role(public.user_role) from public;
grant execute on function public.claim_role(public.user_role) to authenticated;
