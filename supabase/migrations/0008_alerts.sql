-- 0008_alerts.sql
create table public.alert_subscriptions (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null references auth.users(id) on delete cascade,
  medicine_id   text not null,
  medicine_name text not null,
  radius_km     numeric(3, 1) not null
                  check (radius_km in (1.0, 3.0, 5.0)),
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  unique (user_id, medicine_id)
);

create table public.alert_events (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null references auth.users(id) on delete cascade,
  medicine_id   text not null,
  medicine_name text not null,
  pharmacy_id   text not null references public.pharmacies(id) on delete cascade,
  pharmacy_name text not null,
  fired_at      timestamptz not null default now(),
  seen          boolean not null default false,
  created_at    timestamptz not null default now(),
  unique (user_id, medicine_id, pharmacy_id, fired_at)
);

create index alert_events_user_recent_idx
  on public.alert_events (user_id, fired_at desc);

create table public.push_tokens (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references auth.users(id) on delete cascade,
  token      text not null,
  platform   text not null check (platform in ('android', 'ios')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, token)
);
