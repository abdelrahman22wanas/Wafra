-- 0005_stock_updates.sql
create table public.pharmacy_stock_updates (
  id                       uuid primary key default gen_random_uuid(),
  client_update_id         uuid not null unique,
  pharmacy_id              text not null references public.pharmacies(id) on delete cascade,
  medicine_id              text not null,
  status                   public.stock_status not null,
  source                   public.stock_update_source not null,
  confirmed_by_pharmacist  boolean not null default true,
  reported_at              timestamptz not null, -- client confirmation time
  received_at              timestamptz not null default now(),
  created_by               uuid references auth.users(id) on delete set null default auth.uid(),
  created_at               timestamptz not null default now(),
  constraint stock_updates_confirmed_source
    check (confirmed_by_pharmacist or source = 'pos')
);

create index stock_updates_latest_idx
  on public.pharmacy_stock_updates
    (pharmacy_id, medicine_id, reported_at desc, received_at desc);

create index stock_updates_pharmacy_recent_idx
  on public.pharmacy_stock_updates
    (pharmacy_id, reported_at desc);

create or replace function public.clamp_stock_reported_at()
returns trigger
language plpgsql
as $$
begin
  if new.reported_at > now() + interval '5 minutes' then
    new.reported_at := now();
  end if;
  return new;
end;
$$;

create trigger stock_updates_clamp_reported_at
  before insert on public.pharmacy_stock_updates
  for each row execute function public.clamp_stock_reported_at();
