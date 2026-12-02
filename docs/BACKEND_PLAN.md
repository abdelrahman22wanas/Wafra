# Wafra backend plan — Supabase

Status: **design only.** This document adds no application code. It does not
change ranking, safety or privacy rules, and it does not touch the Android
`applicationId` (`io.github.abdelrahman22wanas.wafra`) or `namespace`.

Phase 1 stays exactly as shipped: the 25,066-row medicine catalog is bundled
SQLite (`assets/db/drugs_v1.db`, `kCatalogDataVersion = 3`) and is searched
offline. Supabase is for the data that must be shared between devices:
accounts, pharmacies, stock reports, patient reports, opening hours, alerts,
saved lists and (later) pharmacy-verified barcode mappings.

The existing client rules remain the source of truth:

- A patient report is a `PharmacyDispute`. It never sets or refreshes stock.
- Only a pharmacist/POS-confirmed update sets or refreshes stock, and a
  confirmed update clears the dispute for that pair.
- Alerts fire only for a confirmed, fresh, available record with no active
  dispute, inside the patient's chosen radius.
- Barcode links stay personal and device-only until a pharmacy-verified mapping
  exists. Wafra never guesses a medicine from a barcode.
- Ranking, tier order and weights stay in the client (`RankingConfig`,
  `rankStockEntries`). The backend returns raw rows; it does not rank.
- Prescription status stays `unknown` unless the curated local override says
  otherwise. The backend does not invent an OTC flag.
- Exact location never leaves the device. The client sends only the chosen
  alert radius; any future server-side matching uses a coarse, consented
  geohash, never raw GPS.

---

## 1. Architecture

```
Flutter app
├── bundled SQLite catalog (local, read-only)        medicines, FTS5 search
├── Supabase Auth (phone OTP)                        session in secure storage
├── Supabase Postgres + RLS                          pharmacies, stock, reports,
│                                                    hours, alerts, saved lists
├── Supabase Realtime                                stock changes, alert events
├── local outbox (SharedPreferences)                 offline stock updates
└── Edge Functions (service role)                    alert fan-out, verification,
                                                     account deletion, cleanup
```

Why Supabase:

- Postgres with row-level security fits the “one pharmacy can only write its
  own rows” rule directly.
- Phone OTP matches the existing Egyptian mobile login flow.
- Realtime gives Feature 4 a cross-device trigger without a custom socket
  server.
- Edge Functions cover the few operations that need the service role.

The medicine catalog is **not** copied to Supabase in Phase 2. Medicine IDs in
the backend are the same stable IDs the bundled catalog already uses. There is
no foreign key from `medicine_id` to a catalog table, because the catalog is an
asset, not a server table. If the catalog ever moves server-side, add a
read-only `medicines` mirror in a later migration and keep the existing IDs.

---

## 2. Data ownership

| Data | Owner | Notes |
| --- | --- | --- |
| Medicine catalog, FTS5 search, curation JSON | Device (bundled) | 25,066 rows; `kCatalogDataVersion` 3 |
| Recent searches | Device | `recent_searches_v2` |
| Onboarding flag | Device | `onboarding_seen_v1` |
| Anonymous install id | Device | `anonymous_install_id`; sent only as `reporter_id` |
| Personal barcode links | Device | `barcode_links_v1`; never uploaded |
| Offline stock outbox | Device | `pharmacy_pending_updates_v1`; drains to Supabase |
| Portal recent items | Device | `pharmacy_recent_items_v1` |
| Auth session/token | Device secure storage | Supabase session |
| Notification permission | OS/device | Never stored server-side |
| Exact location | Device | Only radius is sent; no raw GPS |
| Accounts, roles, verification | Supabase | `profiles` |
| Pharmacies | Supabase | `pharmacies` |
| Stock reports | Supabase | `pharmacy_stock_updates`, append-only |
| Patient reports | Supabase | `pharmacy_disputes`; never stock |
| Opening hours | Supabase | `pharmacy_hours` |
| Alert subscriptions/events | Supabase | `alert_subscriptions`, `alert_events` |
| Saved medicines/pharmacies | Supabase | `saved_medicines`, `saved_pharmacies` |
| Push tokens | Supabase | `push_tokens` |
| Verified barcode mappings | Supabase (future) | `pharmacy_barcode_links`; not used yet |

Saved lists and alerts move to Supabase in Phase 2, but the app keeps a local
cache so offline reads still work. The local keys stay as the cache/outbox;
they are not deleted on cutover.

---

## 3. Supabase schema (SQL)

The script below is written for a fresh Supabase project (Postgres 15+). It is
split into logical blocks; the migration order in section 5 turns each block
into a file.

### 3.1 Extensions and enums

```sql
-- 0001_extensions_enums.sql
create extension if not exists pgcrypto;

create type public.user_role as enum ('patient', 'pharmacist');

-- Dart StockStatus: inStock -> 'in_stock', low -> 'low', out -> 'out'
create type public.stock_status as enum ('in_stock', 'low', 'out');

-- Dart StockUpdateSource: pharmacist -> 'pharmacist', pos -> 'pos'
create type public.stock_update_source as enum ('pharmacist', 'pos');

-- Dart StockDisputeReason: notThere -> 'not_there',
-- wrongItem -> 'wrong_item', closed -> 'closed'
create type public.dispute_reason as enum ('not_there', 'wrong_item', 'closed');

-- Dart BarcodeLinkSource: user -> 'user', pharmacy -> 'pharmacy'
create type public.barcode_link_source as enum ('user', 'pharmacy');
```

### 3.2 Pharmacies

```sql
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
```

`id` is `text` because the Phase 1 mock pharmacies already use string IDs and
the client stores them in `saved_pharmacies_v1`. Phase 2 can keep those IDs or
backfill them; the column type does not change.

### 3.3 Profiles, roles and the account → pharmacy binding

One account has one role. A pharmacist account can be bound to **one** pharmacy;
that binding lives in `profiles.pharmacy_id`. Verification is an operator
action, not a client write.

```sql
-- 0003_profiles_auth.sql
create table public.profiles (
  id                    uuid primary key references auth.users(id) on delete cascade,
  phone_e164            text unique,
  role                  public.user_role not null default 'patient',
  role_confirmed_at     timestamptz,
  pharmacy_id           text references public.pharmacies(id) on delete set null,
  pharmacy_verified     boolean not null default false,
  pharmacy_verified_at  timestamptz,
  pharmacy_verified_by  uuid references auth.users(id) on delete set null,
  display_name          text,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now(),
  constraint verified_pharmacy_requires_binding
    check (not pharmacy_verified or pharmacy_id is not null),
  constraint patient_has_no_pharmacy
    check (role = 'pharmacist' or pharmacy_id is null)
);

create index profiles_pharmacy_idx
  on public.profiles (pharmacy_id)
  where pharmacy_id is not null;

-- Every auth user gets a profile. Role selection happens later via claim_role.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, phone_e164)
  values (new.id, new.phone)
  on conflict (id) do nothing;
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
```

`claim_role` is the only client-callable role write. It works once, so an
account cannot flip between patient and pharmacist later.

```sql
create or replace function public.claim_role(p_role public.user_role)
returns public.profiles
language plpgsql
security definer
set search_path = public
as $$
declare
  result public.profiles;
begin
  if auth.uid() is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;

  update public.profiles
     set role = p_role,
         role_confirmed_at = now(),
         updated_at = now()
   where id = auth.uid()
     and role_confirmed_at is null;

  if not found then
    raise exception 'role already confirmed' using errcode = 'P0001';
  end if;

  select * into result from public.profiles where id = auth.uid();
  return result;
end;
$$;
```

Operator verification (service role only, run from the Supabase dashboard, an
admin script or an Edge Function):

```sql
-- Example: bind and verify a pharmacist account. Run with the service role.
update public.profiles
   set role = 'pharmacist',
       pharmacy_id = 'ph_001',
       pharmacy_verified = true,
       pharmacy_verified_at = now(),
       pharmacy_verified_by = null,
       updated_at = now()
 where id = '<auth-user-uuid>';
```

### 3.4 Opening hours

`days` is the exact JSON shape of `OpeningHours.toJson()['days']`: seven
entries, Monday → Sunday, each `{ "periods": [{ "open": 480, "close": 1440 }] }`.
`night_duty` is separate.

```sql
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
```

The client still runs `OpeningHours.validate()` before saving. The database
check is a backstop for the seven-day shape; the richer rules (no equal times,
no overlaps, not all closed unless explicitly confirmed) stay in
`lib/shared/models/opening_hours.dart`.

### 3.5 Stock reports (append-only, confirmed sources only)

```sql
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
```

`client_update_id` makes offline retries idempotent: a duplicate insert can be
treated as “already synced”. A stale queued update is still stored for history,
but it does not become the latest row because the read functions order by
`reported_at desc, received_at desc`. The client's last-write-wins rule is
therefore preserved.

A future client timestamp is clamped so a bad device clock cannot pin a record
at the top of the list forever:

```sql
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
```

### 3.6 Patient reports (disputes)

A dispute never writes `pharmacy_stock_updates`. It can only flag “Needs check”
and lower the client-side reliability input for 48 h, exactly as
`RankingConfig.disputeExpiry` does today.

```sql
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
```

`reporter_id` is the existing `anonymousInstallIdProvider` value (a random
32-hex per-install id). It is never the phone number and never a profile id.
`reported_on` is the server's UTC submission day, so a client cannot backdate a
report to bypass the daily limit.

A confirmed update clears every open dispute for the pair, but only when that
update is the current latest row:

```sql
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
```

There is deliberately **no** trigger in the other direction: inserting or
resolving a dispute never changes stock.

### 3.7 Read functions (the client's stock queries)

Patients need the stock and a boolean “Needs check”, but they must never read
the reporter, the note or the report row. These security-definer functions
return only the safe fields.

```sql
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
```

```sql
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
```

The client splits the result into the confirmed in-stock group and the separate
“Needs check” group, then caps each group to its existing limit. The 48-hour
window is the SQL copy of `RankingConfig.disputeExpiry`; if that constant ever
changes, change both.

### 3.8 Alerts

```sql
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
```

Phase 2a keeps alert matching on the device (the existing
`isAlertWorthyCandidate` rule) and syncs subscriptions/events. Phase 2b moves
matching to an Edge Function:

- only rows with `status in ('in_stock','low')`,
- `(confirmed_by_pharmacist or source = 'pos')`,
- `reported_at > now() - interval '24 hours'`,
- no active dispute,
- inside the subscription radius,
- no seen event for the pair and no event in the last 24 h.

The Edge Function inserts `alert_events` with the service role and sends push
notifications. It never uses a patient report as a stock signal.

### 3.9 Saved lists

```sql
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
```

### 3.10 Verified barcode mappings (future, not used in Phase 2a)

Personal barcode links stay in `barcode_links_v1` on the device. This table is
for the later phase where a verified pharmacy publishes an authoritative
barcode → medicine mapping. It is read-only for patients and is never written by
the current app.

```sql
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
```

### 3.11 Updated-at trigger

```sql
-- 0011_touch_updated_at.sql
create or replace function public.touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger profiles_touch_updated_at
  before update on public.profiles
  for each row execute function public.touch_updated_at();

create trigger pharmacies_touch_updated_at
  before update on public.pharmacies
  for each row execute function public.touch_updated_at();

create trigger pharmacy_hours_touch_updated_at
  before update on public.pharmacy_hours
  for each row execute function public.touch_updated_at();

create trigger alert_subscriptions_touch_updated_at
  before update on public.alert_subscriptions
  for each row execute function public.touch_updated_at();

create trigger push_tokens_touch_updated_at
  before update on public.push_tokens
  for each row execute function public.touch_updated_at();
```

### 3.12 Helper functions and RLS

```sql
-- 0012_rls_grants.sql
create or replace function public.jwt_role()
returns text
language sql
stable
as $$
  select case
    when nullif(current_setting('request.jwt.claim.role', true), '') is not null
      then current_setting('request.jwt.claim.role', true)
    when nullif(current_setting('request.jwt.claims', true), '') is not null
      then (current_setting('request.jwt.claims', true)::jsonb ->> 'role')
    else 'anon'
  end;
$$;

create or replace function public.is_verified_pharmacist()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce((
    select role = 'pharmacist'
       and pharmacy_verified
       and pharmacy_id is not null
    from public.profiles
    where id = auth.uid()
  ), false);
$$;

create or replace function public.owns_pharmacy(p_pharmacy_id text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce((
    select pharmacy_id = p_pharmacy_id
       and pharmacy_verified
    from public.profiles
    where id = auth.uid()
  ), false);
$$;

-- Profiles: own row only; only display_name is client-writable.
alter table public.profiles enable row level security;

create policy profiles_select_own
  on public.profiles for select to authenticated
  using (id = auth.uid());

create policy profiles_update_own
  on public.profiles for update to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

-- Pharmacies: public read; writes are operator/service-role only.
alter table public.pharmacies enable row level security;

create policy pharmacies_read_all
  on public.pharmacies for select to anon, authenticated
  using (true);

-- Opening hours: public read; only the bound, verified pharmacy writes.
alter table public.pharmacy_hours enable row level security;

create policy pharmacy_hours_read_all
  on public.pharmacy_hours for select to anon, authenticated
  using (true);

create policy pharmacy_hours_insert_own
  on public.pharmacy_hours for insert to authenticated
  with check (public.owns_pharmacy(pharmacy_id));

create policy pharmacy_hours_update_own
  on public.pharmacy_hours for update to authenticated
  using (public.owns_pharmacy(pharmacy_id))
  with check (public.owns_pharmacy(pharmacy_id));

create policy pharmacy_hours_delete_own
  on public.pharmacy_hours for delete to authenticated
  using (public.owns_pharmacy(pharmacy_id));

-- Stock: public read of the safe columns; only the bound pharmacist inserts.
alter table public.pharmacy_stock_updates enable row level security;

create policy stock_updates_read_all
  on public.pharmacy_stock_updates for select to anon, authenticated
  using (true);

create policy stock_updates_insert_own_pharmacy
  on public.pharmacy_stock_updates for insert to authenticated
  with check (
    public.owns_pharmacy(pharmacy_id)
    and source = 'pharmacist'
    and confirmed_by_pharmacist = true
    and created_by = auth.uid()
  );

-- No update/delete policy: stock history is append-only for clients.

-- Disputes: any signed-in patient can insert; only the bound pharmacy can read.
alter table public.pharmacy_disputes enable row level security;

create policy disputes_insert_authenticated
  on public.pharmacy_disputes for insert to authenticated
  with check (resolved_at is null);

create policy disputes_select_own_pharmacy
  on public.pharmacy_disputes for select to authenticated
  using (public.owns_pharmacy(pharmacy_id));

-- No update/delete policy: the confirmed-update trigger resolves disputes.

-- Alert subscriptions: own rows.
alter table public.alert_subscriptions enable row level security;

create policy alert_subscriptions_select_own
  on public.alert_subscriptions for select to authenticated
  using (user_id = auth.uid());

create policy alert_subscriptions_insert_own
  on public.alert_subscriptions for insert to authenticated
  with check (user_id = auth.uid());

create policy alert_subscriptions_update_own
  on public.alert_subscriptions for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

create policy alert_subscriptions_delete_own
  on public.alert_subscriptions for delete to authenticated
  using (user_id = auth.uid());

-- Alert events: own rows. Phase 2a allows the client to insert its own events;
-- drop the insert policy when Phase 2b moves matching to the Edge Function.
alter table public.alert_events enable row level security;

create policy alert_events_select_own
  on public.alert_events for select to authenticated
  using (user_id = auth.uid());

create policy alert_events_insert_own_phase_2a
  on public.alert_events for insert to authenticated
  with check (user_id = auth.uid());

create policy alert_events_update_own
  on public.alert_events for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

create policy alert_events_delete_own
  on public.alert_events for delete to authenticated
  using (user_id = auth.uid());

-- Push tokens: own rows.
alter table public.push_tokens enable row level security;

create policy push_tokens_select_own
  on public.push_tokens for select to authenticated
  using (user_id = auth.uid());

create policy push_tokens_insert_own
  on public.push_tokens for insert to authenticated
  with check (user_id = auth.uid());

create policy push_tokens_update_own
  on public.push_tokens for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

create policy push_tokens_delete_own
  on public.push_tokens for delete to authenticated
  using (user_id = auth.uid());

-- Saved lists: own rows.
alter table public.saved_medicines enable row level security;

create policy saved_medicines_all_own
  on public.saved_medicines for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

alter table public.saved_pharmacies enable row level security;

create policy saved_pharmacies_all_own
  on public.saved_pharmacies for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- Verified barcode mappings: public read; bound pharmacy writes (future).
alter table public.pharmacy_barcode_links enable row level security;

create policy barcode_links_read_verified
  on public.pharmacy_barcode_links for select to anon, authenticated
  using (verified_at is not null);

create policy barcode_links_insert_own_pharmacy
  on public.pharmacy_barcode_links for insert to authenticated
  with check (
    public.owns_pharmacy(pharmacy_id)
    and (verified_by is null or verified_by = auth.uid())
  );

create policy barcode_links_update_own_pharmacy
  on public.pharmacy_barcode_links for update to authenticated
  using (public.owns_pharmacy(pharmacy_id))
  with check (
    public.owns_pharmacy(pharmacy_id)
    and (verified_by is null or verified_by = auth.uid())
  );

create policy barcode_links_delete_own_pharmacy
  on public.pharmacy_barcode_links for delete to authenticated
  using (public.owns_pharmacy(pharmacy_id));
```

### 3.13 Grants (least privilege)

Supabase grants broad table privileges to `anon` and `authenticated` by default.
Revoke them and grant only the columns the client needs. In particular, patients
must never receive `pharmacy_disputes.reporter_id` or
`pharmacy_stock_updates.created_by`.

```sql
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
```

`profiles` select is own-row only, so a pharmacist cannot read another user’s
phone. `pharmacy_disputes` select is bound-pharmacy only, and the granted
columns omit `reporter_id` and `client_dispute_id`. The patient-facing stock
functions expose only `has_active_dispute`, never the note or reporter.

### 3.14 Realtime

```sql
-- 0014_realtime.sql
alter publication supabase_realtime add table public.pharmacy_stock_updates;
alter publication supabase_realtime add table public.alert_events;
```

Realtime respects RLS. `pharmacy_stock_updates` is public-read, so stock changes
reach patients. `alert_events` is own-row only, so a patient receives only their
own alerts. The client should still re-fetch the authoritative row on reconnect;
Realtime is a trigger, not a cache.

### 3.15 Dev seed (never run in production)

```sql
-- 0015_seed_dev.sql (dev/staging only)
insert into public.pharmacies
  (id, name, name_ar, address, address_ar, phone, latitude, longitude, is_mock, is_verified)
values
  ('ph_001', 'Al Nour Pharmacy', 'صيدلية النور',
   'Kafr Az-Zayyat, Gharbia', 'كفر الزيات، الغربية',
   '01000000001', 30.8300, 30.8100, true, true),
  ('ph_002', 'Al Shifa Pharmacy', 'صيدلية الشفاء',
   'Kafr Az-Zayyat, Gharbia', 'كفر الزيات، الغربية',
   '01000000002', 30.8320, 30.8120, true, true)
on conflict (id) do nothing;
```

---

## 4. Repository interfaces to implement

The app keeps `CatalogRepository` as the call-site contract. Internally it is
split into a local medicine catalog and a remote pharmacy/stock side, and a
composite adapter delegates to both. That way Feature 2/3/4/6 providers do not
change.

### 4.1 Medicine catalog (stays local)

```dart
/// Bundled SQLite catalog. No network.
abstract interface class MedicineCatalogRepository {
  Future<List<Medicine>> allMedicines();
  Future<List<Medicine>> searchMedicines(String query);
  Future<Medicine?> medicineById(String id);
}
```

The existing `CatalogDatabase` / `SqliteCatalogRepository` implements this
unchanged. `allMedicines()` remains a local-only call; never fetch 25k rows over
the network.

### 4.2 Pharmacies and hours (Supabase)

```dart
abstract interface class PharmacyRepository {
  Future<List<Pharmacy>> allPharmacies();
  Future<Pharmacy?> pharmacyById(String id);

  Future<OpeningHours?> hoursFor(String pharmacyId);
  Future<void> setPharmacyHours(String pharmacyId, OpeningHours hours);

  /// Realtime updates for the pharmacy list/hours, or null when disabled.
  Stream<void>? watchPharmacies();
}
```

### 4.3 Stock (Supabase + local outbox)

```dart
abstract interface class StockRepository {
  Future<List<StockCandidate>> stockCandidatesFor(String medicineId);
  Future<PharmacyStockUpdate?> latestUpdate(
    String pharmacyId,
    String medicineId,
  );

  /// Confirmed pharmacist/POS write. The Supabase implementation maps
  /// [PharmacyStockUpdate] to a row and sends a fresh client_update_id.
  Future<void> recordUpdate(PharmacyStockUpdate update);

  Future<PharmacyStockListing> inStockAtPharmacy(
    String pharmacyId, {
    int limit = 20,
  });

  Stream<String>? watchStockFor(String medicineId);
}
```

The offline queue stays in `LocalSyncRepository` (`pharmacy_pending_updates_v1`).
A new service drains it:

```dart
abstract interface class StockSyncService {
  Future<SyncResult> drain();
}
```

Drain rules, unchanged from `PharmacyTools.syncPending()`:

- oldest queued update first;
- if the stored report is newer, drop the queued item;
- otherwise insert it (idempotent by `client_update_id`);
- always remove the item from the local queue;
- `Undo` sends a **new** update with the previous status and `reportedAt = now()`
  (the server orders by `reported_at`, so replaying an old timestamp would not
  restore the previous state).

### 4.4 Patient reports (Supabase)

```dart
abstract interface class DisputeRepository {
  Future<DisputeReportResult> reportDispute(PharmacyDispute dispute);
  Future<PharmacyDispute?> latestDispute(
    String pharmacyId,
    String medicineId,
  );
  Future<List<PharmacyDispute>> disputesFor(String pharmacyId);
}
```

`reportDispute` maps to an insert. A unique violation on
`(pharmacy_id, medicine_id, reporter_id, reported_on)` is
`DisputeReportResult.alreadyReportedToday`. `disputesFor` reads the granted
columns; `reporterId` is not granted to the pharmacy, so the adapter maps it to
a redacted placeholder (the UI never shows it). If that is too implicit, add a
`PharmacyDisputeSummary` read model in the app and keep `PharmacyDispute` for
writes.

### 4.5 Account and pharmacy binding (Supabase)

```dart
abstract interface class PharmacyAccountRepository {
  Future<AuthSession?> session();
  Future<void> claimRole(UserRole role);
  Future<Pharmacy?> myPharmacy();
  Future<bool> isVerified();
  Future<void> refresh();
}
```

`myPharmacy()` reads `profiles.pharmacy_id` and then
`PharmacyRepository.pharmacyById`. The Phase 1 phone-hash mock
(`myPharmacyProvider`) is removed only when a real binding exists; until then
`USE_MOCKS=true` keeps the mock path.

### 4.6 Auth (Supabase)

Extend the existing `AuthRepository` rather than replacing it:

```dart
abstract interface class AuthRepository {
  Future<AuthSession?> loadSession();
  Future<void> saveSession(AuthSession session);
  Future<void> clearSession();
  Future<bool> loadOnboardingSeen();
  Future<void> saveOnboardingSeen(bool seen);
  Future<void> wipeLocalData();

  // Supabase phone OTP additions
  Future<void> requestOtp(String rawPhone);
  Future<AuthSession> verifyOtp({
    required String rawPhone,
    required String code,
    required UserRole role,
  });
}
```

`verifyOtp` creates the Supabase session, calls `claim_role` once, reads the
profile and returns the local `AuthSession`. The local `phone` format stays
`01xxxxxxxxx`; Supabase stores E.164 in `auth.users.phone` and
`profiles.phone_e164`.

### 4.7 Alerts (Supabase, with local cache)

```dart
abstract interface class AlertsRepository {
  Future<List<RestockAlertSubscription>> subscriptions();
  Future<void> upsertSubscription(RestockAlertSubscription subscription);
  Future<void> removeSubscription(String medicineId);

  Future<List<AlertEvent>> events();
  Future<void> addEvent(AlertEvent event); // Phase 2a only
  Future<void> markAllEventsSeen();
  Future<void> clearEvents();

  Stream<List<AlertEvent>>? watchEvents();
}
```

Phase 2a keeps `AlertMonitor.evaluate()` on the device and syncs the result.
Phase 2b drops `addEvent` from the client and lets the Edge Function insert
events with the service role.

### 4.8 Saved lists (Supabase, with local cache)

The existing `SavedRepository` contract stays:

```dart
abstract interface class SavedRepository {
  Future<Set<String>> savedMedicineIds();
  Future<Set<String>> savedPharmacyIds();
  Future<void> setMedicineSaved(String medicineId, bool saved);
  Future<void> setPharmacySaved(String pharmacyId, bool saved);
}
```

The Supabase implementation writes through to Postgres and mirrors the IDs in
`SharedPreferences` for offline reads. On first sign-in, upload the local sets
once, then treat the server as the source of truth.

### 4.9 Barcode links (stays local)

`BarcodeRepository` and `LocalBarcodeRepository` do not change. Do not add a
Supabase implementation for personal links. A separate future
`VerifiedBarcodeRepository` can read `pharmacy_barcode_links` when that feature
is approved.

### 4.10 Composite catalog adapter

```dart
class CompositeCatalogRepository implements CatalogRepository {
  CompositeCatalogRepository({
    required MedicineCatalogRepository medicines,
    required PharmacyRepository pharmacies,
    required StockRepository stock,
    required DisputeRepository disputes,
  });

  // allMedicines / searchMedicines / medicineById -> medicines
  // allPharmacies / pharmacyById / hoursFor / setPharmacyHours -> pharmacies
  // stockCandidatesFor / latestUpdate / recordUpdate / inStockAtPharmacy -> stock
  // reportDispute / latestDispute / disputesFor -> disputes
}
```

`createCatalogRepository()` keeps its current signature and chooses:

- `USE_MOCKS=true` → current `MockCatalogRepository` / local SQLite;
- `USE_MOCKS=false` → `CompositeCatalogRepository` with the Supabase
  implementations.

No provider or screen needs to know which one it received.

---

## 5. Migration order

Run these in order in a fresh Supabase project. Each file is idempotent where
practical, but the intended path is one clean run per environment.

| # | File | Contents |
| --- | --- | --- |
| 1 | `0001_extensions_enums.sql` | `pgcrypto`, `user_role`, `stock_status`, `stock_update_source`, `dispute_reason`, `barcode_link_source` |
| 2 | `0002_pharmacies.sql` | `pharmacies` + geo index |
| 3 | `0003_profiles_auth.sql` | `profiles`, auth-user trigger, `claim_role` |
| 4 | `0004_pharmacy_hours.sql` | `pharmacy_hours` |
| 5 | `0005_stock_updates.sql` | `pharmacy_stock_updates`, timestamp clamp |
| 6 | `0006_disputes.sql` | `pharmacy_disputes`, resolve-on-confirmed-update trigger |
| 7 | `0007_stock_functions.sql` | `stock_candidates`, `pharmacy_stock_listing` |
| 8 | `0008_alerts.sql` | `alert_subscriptions`, `alert_events`, `push_tokens` |
| 9 | `0009_saved.sql` | `saved_medicines`, `saved_pharmacies` |
| 10 | `0010_barcode_links_future.sql` | `pharmacy_barcode_links` (not used yet) |
| 11 | `0011_touch_updated_at.sql` | `updated_at` triggers |
| 12 | `0012_rls_grants.sql` | RLS policies + helper functions |
| 13 | `0013_grants.sql` | least-privilege column grants |
| 14 | `0014_realtime.sql` | Realtime publication |
| 15 | `0015_seed_dev.sql` | dev/staging pharmacies only |

Then, outside SQL:

1. **Auth provider** — enable phone OTP in Supabase Auth, set the SMS provider,
   OTP length and rate limits. Keep the existing `DEV_OTP_CODE` path only for
   `USE_MOCKS=true` builds.
2. **Edge Functions** — deploy:
   - `alerts-evaluate` (scheduled, service role): match subscriptions, insert
     events, send push, enforce the 24 h suppression window.
   - `verify-pharmacy` (admin/service role): bind and verify an account.
   - `delete-account` (service role): delete the auth user; cascades remove
     profile, alerts, saved lists and push tokens.
   - `purge-expired` (scheduled): delete resolved/expired disputes after the
     retention window and old alert events.
3. **Client cutover** — add the Supabase client dependency, implement the
   repositories above, switch `createCatalogRepository()` on `USE_MOCKS`, keep
   the local cache/outbox, and run the existing tests plus new RLS integration
   tests.
4. **Backfill** — on first sign-in, upload local saved lists and alert
   subscriptions; drain the local stock outbox; leave barcode links, recent
   searches and the anonymous install id on the device.
5. **Rollout** — start with `FLAVOR=staging`, mock pharmacies and a closed
   pharmacist group; then `FLAVOR=prod` with real pharmacies. Keep
   `ALLOW_MOCKS_IN_RELEASE=false` for any store build.

Do not change the Android `applicationId`
(`io.github.abdelrahman22wanas.wafra`) or `namespace` as part of this work. No
manifest, signing or package rename is required for Supabase.

---

## 6. What stays local

| Local data | Storage | Why it stays |
| --- | --- | --- |
| Medicine catalog + FTS5 index | `assets/db/drugs_v1.db`, `drugs_manifest.json` | 25,066 rows, offline-first; no runtime fetch |
| Catalog version | `kCatalogDataVersion = 3` | Re-copy the asset on upgrade |
| Curation JSON | `assets/mock/top_medicines.json`, `equivalence_overrides.json`, `rx_overrides.json` | Curated, reviewed, bundled; not user data |
| Recent searches | `recent_searches_v2` | Private, device-only; never sent with identity |
| Onboarding flag | `onboarding_seen_v1` | Device UI state |
| Anonymous install id | `anonymous_install_id` | Pseudonymous; sent only as `reporter_id` for disputes |
| Personal barcode links | `barcode_links_v1` | Personal and unverified; never uploaded |
| Offline stock outbox | `pharmacy_pending_updates_v1` | Local queue; drains to Supabase |
| Portal recent items | `pharmacy_recent_items_v1` | Device convenience list |
| Auth session/token | `FlutterSecureStorage` | Supabase session persistence |
| Notification permission | OS | Never server-side |
| Exact GPS/location | Device | Only the chosen radius is sent |
| Cached read models | In-memory / prefs | Offline reads; server is authoritative when online |
| Golden font path | `WAFRA_GOLDEN_FONT` (test only) | Not a runtime setting |

Saved lists and alert subscriptions are **not** on this list after Phase 2:
they move to Supabase with a local cache. Barcode links stay local until a
pharmacy-verified mapping exists.

---

## 7. Environment variables and release delivery

Flutter reads these with `String.fromEnvironment` / `bool.fromEnvironment`, so
they are compile-time constants. There is no runtime `.env` file in the app.
The existing keys live in `lib/core/config/env.dart`; add the Supabase keys
there (or in a small `SupabaseConfig` class with the same `const` pattern).

### 7.1 App variables (`--dart-define`)

| Variable | Type | Required | Default | Purpose |
| --- | --- | --- | --- | --- |
| `FLAVOR` | `dev` / `staging` / `prod` | yes | `dev` | Logical environment; gates the dev gallery |
| `USE_MOCKS` | bool | yes | `true` | `true` keeps the Phase 1 local/mock repositories |
| `ALLOW_MOCKS_IN_RELEASE` | bool | release only | `false` | Explicit opt-in for a closed-pilot APK with mocks |
| `DEV_OTP_CODE` | string | dev only | `123456` | Fixed OTP for the mock auth flow; must be disabled in prod |
| `SUPABASE_URL` | URL | when `USE_MOCKS=false` | — | `https://<project-ref>.supabase.co` |
| `SUPABASE_ANON_KEY` | string | when `USE_MOCKS=false` | — | Public anon/publishable key; safe to ship with RLS |
| `SUPABASE_FUNCTIONS_URL` | URL | no | derived from `SUPABASE_URL` | Override for a custom Edge Functions domain; if empty, build `${SUPABASE_URL}/functions/v1` at runtime |
| `ENABLE_REALTIME` | bool | no | `true` | Disable Realtime in tests/CI or a low-bandwidth build |
| `API_BASE_URL` | URL | no | `https://api.wafra.example/v1` | Legacy key retained until the old client path is removed |
| `PRIVACY_POLICY_URL` | URL | yes | `https://wafra.example/privacy` | Opened from login |
| `WAFRA_GOLDEN_FONT` | path | tests only | — | Golden-test font override; never a release setting |

Production values:

```text
FLAVOR=prod
USE_MOCKS=false
ALLOW_MOCKS_IN_RELEASE=false
DEV_OTP_CODE=            # empty / not used
SUPABASE_URL=https://<project-ref>.supabase.co
SUPABASE_ANON_KEY=<publishable-anon-key>
ENABLE_REALTIME=true
PRIVACY_POLICY_URL=https://wafra.app/privacy
```

Closed-pilot APK (still mock data, no backend):

```text
FLAVOR=prod
USE_MOCKS=true
ALLOW_MOCKS_IN_RELEASE=true
DEV_OTP_CODE=123456
```

### 7.2 Server/CI-only variables (never in the app)

These must never be passed to `flutter build` or committed. Use CI secrets and
the Supabase dashboard.

| Variable | Used by | Purpose |
| --- | --- | --- |
| `SUPABASE_SERVICE_ROLE_KEY` | Edge Functions, admin scripts, CI | Bypasses RLS; server only |
| `SUPABASE_JWT_SECRET` | Edge Functions / legacy JWT verification | Never ship |
| `SUPABASE_DB_URL` | migrations, backups, CI | Postgres connection string |
| `SUPABASE_ACCESS_TOKEN` | Supabase CLI / CI | Management API token |
| `SUPABASE_PROJECT_ID` | Supabase CLI / CI | Project reference |
| `SUPABASE_ORG_ID` | Supabase CLI / CI | Optional org selector |
| `ALERT_CRON_SECRET` | `alerts-evaluate` / cron | Shared secret for the scheduler |
| `FCM_PROJECT_ID` | push sender | Firebase project |
| `FCM_CLIENT_EMAIL` | push sender | Service-account email |
| `FCM_PRIVATE_KEY` | push sender | Service-account private key |
| `APNS_KEY_ID` | push sender (iOS) | APNs key id |
| `APNS_TEAM_ID` | push sender (iOS) | Apple team id |
| `APNS_PRIVATE_KEY` | push sender (iOS) | APNs private key |
| `APNS_BUNDLE_ID` | push sender (iOS) | App bundle id |

The SMS provider credentials (Twilio/MessageBird/etc.) are configured in the
Supabase Auth dashboard, not in Flutter. Keep them out of the repository.

### 7.3 How a release build receives them

Per-key form:

```bash
flutter build appbundle --release \
  --dart-define=FLAVOR=prod \
  --dart-define=USE_MOCKS=false \
  --dart-define=ALLOW_MOCKS_IN_RELEASE=false \
  --dart-define=SUPABASE_URL=https://<project-ref>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<publishable-anon-key> \
  --dart-define=PRIVACY_POLICY_URL=https://wafra.app/privacy
```

File form (preferred; keep the file out of git):

```json
{
  "FLAVOR": "prod",
  "USE_MOCKS": "false",
  "ALLOW_MOCKS_IN_RELEASE": "false",
  "SUPABASE_URL": "https://<project-ref>.supabase.co",
  "SUPABASE_ANON_KEY": "<publishable-anon-key>",
  "PRIVACY_POLICY_URL": "https://wafra.app/privacy"
}
```

```bash
flutter build appbundle --release \
  --dart-define-from-file=env/prod.json
```

APK variant (same defines):

```bash
flutter build apk --release --split-per-abi \
  --dart-define-from-file=env/prod.json
```

CI example:

```yaml
- name: Build release
  env:
    SUPABASE_URL: ${{ secrets.SUPABASE_URL }}
    SUPABASE_ANON_KEY: ${{ secrets.SUPABASE_ANON_KEY }}
  run: |
    flutter build appbundle --release \
      --dart-define=FLAVOR=prod \
      --dart-define=USE_MOCKS=false \
      --dart-define=ALLOW_MOCKS_IN_RELEASE=false \
      --dart-define=SUPABASE_URL="$SUPABASE_URL" \
      --dart-define=SUPABASE_ANON_KEY="$SUPABASE_ANON_KEY" \
      --dart-define=PRIVACY_POLICY_URL=https://wafra.app/privacy
```

Important:

- `--dart-define` values are embedded in the binary and can be extracted. The
  anon/publishable key is designed to be public and is protected by RLS. The
  service role key, JWT secret, DB URL and APNs/FCM private keys are **not**.
- `String.fromEnvironment` only works when the read is a `const`; keep the
  config class fields `static const`.
- A release build with `USE_MOCKS=true` still throws in
  `Env.assertReleaseSafe()` unless `ALLOW_MOCKS_IN_RELEASE=true`. Keep that
  guard; it prevents shipping the fixed dev OTP by accident.
- `flutter build apk --release --split-per-abi` and
  `flutter build appbundle --release` receive the same defines; choose one per
  channel.
- Do not add the production `env/prod.json` to git. Add `env/` to
  `.gitignore` and document the required keys in the release runbook.

---

## 8. Safety and privacy invariants (must not regress)

| Rule | Where it is enforced |
| --- | --- |
| A patient report never sets/refreshes stock | No dispute → stock trigger; disputes only have an insert policy |
| Only pharmacist/POS sets stock | `stock_updates_confirmed_source` check + insert policy `source = 'pharmacist'`; POS only via service role |
| A confirmed update clears the pair’s dispute | `stock_updates_resolve_disputes` trigger, latest-row only |
| Alerts need confirmed + fresh + available + no dispute | `isAlertWorthyCandidate` on device (Phase 2a) / Edge Function query (Phase 2b) |
| Ranking is client-side and unchanged | Server returns raw status/dispute; `rankStockEntries` stays in the app |
| Notes/reporters are never shown to patients | RLS on `pharmacy_disputes` + column grants; stock functions return only `has_active_dispute` |
| One report per device per pair per day | Unique `(pharmacy_id, medicine_id, reporter_id, reported_on)` |
| One verified pharmacy per account | Single `profiles.pharmacy_id`; `owns_pharmacy()` checks it |
| Barcode links stay personal | `barcode_links_v1` stays local; `pharmacy_barcode_links` is future/read-only |
| Exact location never leaves the device | Client sends only `radius_km`; future server matching uses a coarse consented geohash |
| Unknown Rx stays unknown | No OTC flag in the backend; local `rx_overrides.json` remains the only override |
| No paid placement | No ranking column or weight in the schema |

---

## 9. Open decisions before implementation

These are intentionally **not** decided in this document because they change
product behaviour or need a privacy review:

1. **Server-side alerts and location.** Phase 2a keeps matching on-device, so
   exact location stays local. Phase 2b needs a coarse location (city/geohash)
   or a server-side “near this pharmacy” list; do not send raw GPS without a
   privacy review and explicit consent.
2. **One account per pharmacy.** The schema allows multiple verified staff
   accounts to point at the same `pharmacy_id`. If the pilot needs exactly one,
   add a unique index on `profiles.pharmacy_id` where `pharmacy_verified`.
3. **Dispute retention.** Active disputes expire at 48 h in the client. Decide
   how long resolved/expired rows stay for pharmacy audit (proposed: 90 days,
   then `purge-expired`).
4. **Verified barcode mapping workflow.** Who verifies a mapping, and what
   evidence is required, before `pharmacy_barcode_links` is enabled.
5. **Real pharmacy onboarding.** Address/phone edits are operator-only in this
   plan. If pharmacies should self-serve, add a separate “edit my pharmacy”
   policy and audit trail.

Until those are decided, keep `USE_MOCKS=true` for the shipped pilot and do not
change ranking, safety or privacy behaviour.
