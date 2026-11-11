-- 0009_saved.sql
create table public.saved_medicines (
  user_id     uuid not null references auth.users(id) on delete cascade,
  medicine_id text not null,
  created_at  timestamptz not null default now(),
  primary key (user_id, medicine_id)
);

create table public.saved_pharmacies (
  user_id     uuid not null references auth.users(id) on delete cascade,
  pharmacy_id text not null references public.pharmacies(id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (user_id, pharmacy_id)
);
