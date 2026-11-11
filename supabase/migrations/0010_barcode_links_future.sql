-- 0010_barcode_links_future.sql
create table public.pharmacy_barcode_links (
  barcode      text primary key check (barcode ~ '^[0-9]{8,14}$'),
  medicine_id  text not null,
  pharmacy_id  text not null references public.pharmacies(id) on delete cascade,
  source       public.barcode_link_source not null default 'pharmacy'
                 check (source = 'pharmacy'),
  verified_by  uuid references auth.users(id) on delete set null default auth.uid(),
  verified_at  timestamptz not null default now(),
  created_at   timestamptz not null default now()
);
