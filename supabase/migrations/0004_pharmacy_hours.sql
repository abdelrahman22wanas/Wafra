-- 0004_pharmacy_hours.sql
create table public.pharmacy_hours (
  pharmacy_id  text primary key references public.pharmacies(id) on delete cascade,
  days         jsonb not null,
  night_duty   boolean not null default false,
  updated_by   uuid references auth.users(id) on delete set null default auth.uid(),
  updated_at   timestamptz not null default now(),
  constraint pharmacy_hours_seven_days
    check (jsonb_typeof(days) = 'array' and jsonb_array_length(days) = 7)
);
