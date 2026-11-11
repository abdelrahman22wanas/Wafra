-- 0007_stock_functions.sql
create or replace function public.stock_candidates(p_medicine_id text)
returns table (
  pharmacy_id             text,
  status                  public.stock_status,
  source                  public.stock_update_source,
  confirmed_by_pharmacist boolean,
  reported_at             timestamptz,
  has_active_dispute      boolean
)
language sql
stable
security definer
set search_path = public
as $$
  select
    p.id,
    u.status,
    u.source,
    u.confirmed_by_pharmacist,
    u.reported_at,
    exists (
      select 1
      from public.pharmacy_disputes d
      where d.pharmacy_id = p.id
        and d.medicine_id = p_medicine_id
        and d.resolved_at is null
        and d.reported_at > now() - interval '48 hours'
    ) as has_active_dispute
  from public.pharmacies p
  left join lateral (
    select s.status, s.source, s.confirmed_by_pharmacist, s.reported_at
    from public.pharmacy_stock_updates s
    where s.pharmacy_id = p.id
      and s.medicine_id = p_medicine_id
    order by s.reported_at desc, s.received_at desc
    limit 1
  ) u on true;
$$;

create or replace function public.pharmacy_stock_listing(
  p_pharmacy_id text,
  p_limit int default 20
)
returns table (
  medicine_id        text,
  status             public.stock_status,
  reported_at        timestamptz,
  has_active_dispute boolean
)
language sql
stable
security definer
set search_path = public
as $$
  with latest as (
    select distinct on (s.medicine_id)
      s.medicine_id,
      s.status,
      s.reported_at
    from public.pharmacy_stock_updates s
    where s.pharmacy_id = p_pharmacy_id
    order by s.medicine_id, s.reported_at desc, s.received_at desc
  )
  select
    l.medicine_id,
    l.status,
    l.reported_at,
    exists (
      select 1
      from public.pharmacy_disputes d
      where d.pharmacy_id = p_pharmacy_id
        and d.medicine_id = l.medicine_id
        and d.resolved_at is null
        and d.reported_at > now() - interval '48 hours'
    ) as has_active_dispute
  from latest l
  where l.status in ('in_stock', 'low')
     or exists (
       select 1
       from public.pharmacy_disputes d2
       where d2.pharmacy_id = p_pharmacy_id
         and d2.medicine_id = l.medicine_id
         and d2.resolved_at is null
         and d2.reported_at > now() - interval '48 hours'
     )
  order by l.reported_at desc
  limit greatest(coalesce(p_limit, 20), 1) * 2;
$$;
