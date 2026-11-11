-- 0006_disputes.sql
create table public.pharmacy_disputes (
  id                 uuid primary key default gen_random_uuid(),
  client_dispute_id  uuid not null unique,
  pharmacy_id        text not null references public.pharmacies(id) on delete cascade,
  medicine_id        text not null,
  reason             public.dispute_reason not null,
  note               text check (note is null or char_length(note) <= 200),
  reporter_id        text not null
                       check (char_length(reporter_id) between 16 and 128),
  reported_at        timestamptz not null default now(),
  reported_on        date not null default ((now() at time zone 'UTC')::date),
  resolved_at        timestamptz,
  created_at         timestamptz not null default now(),
  -- One report per (pharmacy, medicine) per anonymous install per UTC day.
  unique (pharmacy_id, medicine_id, reporter_id, reported_on)
);

create index disputes_pharmacy_active_idx
  on public.pharmacy_disputes (pharmacy_id, reported_at desc)
  where resolved_at is null;

create index disputes_pair_idx
  on public.pharmacy_disputes (pharmacy_id, medicine_id, reported_at desc);

create or replace function public.resolve_disputes_after_confirmed_update()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if not (new.confirmed_by_pharmacist or new.source = 'pos') then
    return new;
  end if;

  -- A stale queued write must not clear a newer dispute state.
  if exists (
    select 1
    from public.pharmacy_stock_updates s
    where s.pharmacy_id = new.pharmacy_id
      and s.medicine_id = new.medicine_id
      and s.id <> new.id
      and (
        s.reported_at > new.reported_at
        or (s.reported_at = new.reported_at and s.received_at > new.received_at)
      )
  ) then
    return new;
  end if;

  update public.pharmacy_disputes
     set resolved_at = now()
   where pharmacy_id = new.pharmacy_id
     and medicine_id = new.medicine_id
     and resolved_at is null;

  return new;
end;
$$;

create trigger stock_updates_resolve_disputes
  after insert on public.pharmacy_stock_updates
  for each row execute function public.resolve_disputes_after_confirmed_update();
