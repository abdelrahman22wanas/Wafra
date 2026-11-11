-- 0002_pharmacies.sql
create table public.pharmacies (
  id            text primary key,
  name          text not null,
  name_ar       text,
  address       text not null,
  address_ar    text,
  phone         text not null,
  latitude      double precision not null
                  check (latitude between -90 and 90),
  longitude     double precision not null
                  check (longitude between -180 and 180),
  is_mock       boolean not null default false,
  is_verified   boolean not null default false,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

create index pharmacies_geo_idx
  on public.pharmacies (latitude, longitude);
