-- 0014_realtime.sql
alter publication supabase_realtime add table public.pharmacy_stock_updates;
alter publication supabase_realtime add table public.alert_events;
