# Wafra admin web portal plan

**Status: design only — 2026-11-07.** This document adds no application, web or
migration code. It does not change ranking, safety or privacy rules. It extends
`docs/BACKEND_PLAN.md`; that document remains the source of truth for the
existing Supabase schema, RLS, functions and invariants.

The portal is an internal staff tool for the future Supabase backend. It is not
part of the Flutter app, it is not a patient-facing website, and it does not
replace the pharmacy screens inside the mobile app.

---

## 1. What the portal is for

The portal has eight required pages:

1. **Approvals** — verify pharmacist accounts and bind them to a pharmacy.
2. **Directory** — maintain pharmacy master data and opening hours.
3. **Catalogue quality** — inspect the bundled medicine catalog and triage data
   issues.
4. **Prescription status** — curate OTC / prescription-only overrides.
5. **Equivalence review** — propose and review exclusions and preferred brands
   for exact equivalents, with a proposer/reviewer split.
6. **Dashboard** — anonymised operational and clinical aggregates.
7. **Export** — controlled CSV/JSON extracts with no patient-level data.
8. **Audit log** — append-only record of portal actions.

A small supporting screen manages portal users and settings. It is described in
§4.9 but is not one of the eight required pages.

### 1.1 What this plan deliberately does not do

- It does not change `RankingConfig` or `rankStockEntries`.
- It does not add a ranking-config table, page or function. Ranking stays
  client-side and read-only.
- It does not let the portal edit stock, disputes, alerts, saved lists, barcode
  links or patient data.
- It does not change the mobile roles `patient` and `pharmacist`.
- It does not change the exact-equivalence rule in `MedicineMatching`.
- It does not change the rule that an unlisted medicine stays
  `RxStatus.unknown`.
- It does not add paid placement, sponsored results or a ranking column.
- It does not change the shipped pilot’s privacy behaviour. The privacy policy
  must be updated before the backend or portal is deployed; that is a separate
  task, not part of this plan.

### 1.2 Source material

| Source | What this plan takes from it |
| --- | --- |
| `docs/BACKEND_PLAN.md` | Existing tables, RLS, functions, migration order, invariants |
| `lib/core/config/ranking_config.dart` | Read-only ranking weights and constants |
| `lib/shared/domain/ranking.dart` | Ranking is client-side; backend returns raw rows |
| `lib/shared/domain/medicine_matching.dart` | Exact-equivalence rule that must not change |
| `lib/shared/data/curation/rx_overrides.dart` | Existing Rx prefix matching and safe unknown default |
| `lib/shared/data/curation/equivalence_overrides.dart` | Existing excluded/preferred semantics |
| `assets/mock/rx_overrides.json` | Bundled fallback, currently version 1 |
| `assets/mock/equivalence_overrides.json` | Bundled fallback, currently version 1 |
| `docs/DATA_QUALITY.md` | Catalogue metrics and limitations |
| `docs/PRIVACY_POLICY_en.md`, `docs/PRIVACY_POLICY_ar.md` | Current privacy boundaries |

---

## 2. Roles and permissions

### 2.1 Portal accounts are separate from mobile roles

The existing `public.user_role` enum stays exactly `('patient', 'pharmacist')`.
The portal does **not** add `admin` or `reviewer` to that enum, because that
would change the mobile role model and the meaning of `claim_role`.

Portal roles live in a separate table:

```text
public.portal_users
  id           uuid primary key references auth.users(id)
  role         public.portal_role   -- owner | admin | reviewer | curator | analyst
  display_name text
  is_active    boolean
```

A portal user is a Supabase Auth user with a `portal_users` row. The existing
`handle_new_user` trigger still creates a `profiles` row for every auth user, so
portal users get a default `patient` profile. That is intentional and does not
grant them pharmacist powers. Provisioning must ensure a portal account is not
bound to a pharmacy and is not `pharmacy_verified`; the portal must never use a
staff account as a pharmacist account.

Residual risk: a portal user could use the mobile API as a patient (for example,
file a dispute), or call `claim_role('pharmacist')` and submit a verification
request. The MVP controls are the approval four-eyes rule and the check that the
caller is not bound to a pharmacy; they do not prevent two staff accounts
colluding. If strict separation is required later, add a staff flag and exclude
staff from `claim_role` and mobile write policies in a separately approved
change. This plan does not change mobile RLS.

### 2.2 Role definitions

| Role | Purpose | Typical holder |
| --- | --- | --- |
| `owner` | Accountable owner of the portal and its data. Full access, including portal-user management, settings, audit and publishing. | Project owner / clinical lead |
| `admin` | Operations lead. Runs approvals, directory, curation publishing, exports and audit. Cannot manage owners. | Operations manager |
| `reviewer` | Clinical reviewer. Decides pharmacist approvals and reviews Rx/equivalence proposals. Can propose but cannot publish. | Pharmacist reviewer |
| `curator` | Clinical curator. Triages catalogue issues and proposes Rx/equivalence changes. Cannot review or publish. | Pharmacist curator |
| `analyst` | Read-only metrics and aggregate exports. No clinical writes, approvals or audit access. | Analyst / observer |

The proposer/reviewer split is a **permission and workflow** split, not a
separate login type. A reviewer may propose a change, but cannot review their
own proposal. A curator can propose but never review or publish.

### 2.3 Permission matrix

| Permission | Owner | Admin | Reviewer | Curator | Analyst |
| --- | :---: | :---: | :---: | :---: | :---: |
| `portal.access` | ✓ | ✓ | ✓ | ✓ | ✓ |
| `portal_users.read` | ✓ | ✓ | — | — | — |
| `portal_users.manage` | ✓ | ✓ | — | — | — |
| `portal_users.manage_owners` | ✓ | — | — | — | — |
| `approvals.read` | ✓ | ✓ | ✓ | ✓ | — |
| `approvals.decide` | ✓ | ✓ | ✓ | — | — |
| `approvals.reveal_contact` | ✓ | ✓ | ✓ | — | — |
| `directory.read` | ✓ | ✓ | ✓ | ✓ | ✓ |
| `directory.write` | ✓ | ✓ | — | — | — |
| `directory.verify` | ✓ | ✓ | — | — | — |
| `catalogue.read` | ✓ | ✓ | ✓ | ✓ | ✓ |
| `catalogue.triage` | ✓ | ✓ | — | ✓ | — |
| `rx.read` | ✓ | ✓ | ✓ | ✓ | — |
| `rx.propose` | ✓ | ✓ | ✓ | ✓ | — |
| `rx.review` | ✓ | ✓ | ✓ | — | — |
| `rx.publish` | ✓ | ✓ | — | — | — |
| `equivalence.read` | ✓ | ✓ | ✓ | ✓ | — |
| `equivalence.propose` | ✓ | ✓ | ✓ | ✓ | — |
| `equivalence.review` | ✓ | ✓ | ✓ | — | — |
| `equivalence.publish` | ✓ | ✓ | — | — | — |
| `dashboard.read` | ✓ | ✓ | ✓ | ✓ | ✓ |
| `export.request` | ✓ | ✓ | — | — | ✓ |
| `export.download` | ✓ | ✓ | — | — | ✓ |
| `export.audit` | ✓ | ✓ | — | — | — |
| `audit.read` | ✓ | ✓ | — | — | — |
| `settings.read` | ✓ | ✓ | — | — | — |
| `settings.write` | ✓ | — | — | — | — |

`export.request` for the analyst is limited to aggregate exports:
`directory_csv`, `catalogue_quality_csv`, `curation_bundle_json` and
`dashboard_csv`. `audit_csv` additionally requires `export.audit` and
`audit.read`.

### 2.4 Four-eyes and conflict rules

- **Curation:** `proposed_by <> reviewed_by` is enforced by a table check and by
  `portal_curation_proposal_review`. A reviewer cannot approve their own
  proposal, even if they are an owner. A curator cannot review or publish.
  Publishing requires `status = 'approved'` and a non-null reviewer.
- **Approvals:** a reviewer cannot decide their own profile or request
  (`profile_id <> auth.uid()`). Portal accounts must not be bound to a pharmacy,
  so a staff member cannot approve a pharmacy they operate.
- **Directory verification:** `is_verified` is a separate permission from
  editing. A reason is required and every change is audited.
- **Last owner:** the last active `owner` cannot be demoted or deactivated.
  Nobody can deactivate themselves.
- **Exports:** audit exports require both `audit.read` and `export.audit`.
  Every export request and download is audited.

### 2.5 Authentication, MFA and sessions

- Supabase Auth with email/password and TOTP MFA. No public sign-up; accounts
  are invite-only through the owner/admin screen.
- All portal permissions require `aal2` (MFA completed). The pre-MFA screen uses
  Supabase Auth's `getAuthenticatorAssuranceLevel()` (`currentLevel` /
  `nextLevel`), not a portal RPC, so it can route an unenrolled user to TOTP
  enrolment before `portal_me` is callable.
- The MVP assumes email/password + TOTP. If SSO is chosen, the IdP must enforce
  MFA and `portal_require_permission` must accept the IdP's MFA assertion
  instead of requiring Supabase `aal2`; that is a separate design change.
- Idle timeout: 30 minutes, with a warning at 25 minutes. Absolute session
  lifetime: 8 hours. Supabase access tokens are short-lived and refresh tokens
  rotate.
- The browser uses only the Supabase anon/publishable key. The service-role key
  never reaches the client; privileged auth operations run in Edge Functions.
- The portal is served from a separate subdomain (for example
  `admin.wafra.app`), with `noindex`, HSTS, a strict CSP, `frame-ancestors
  'none'`, and no third-party analytics or advertising scripts. An IP allowlist
  or VPN is recommended for the pilot.
- **Owner bootstrap.** No owner account is seeded in a hosted project. In the
  Supabase dashboard, create the auth user under Authentication > Users (the
  email and password are entered there, never in git). The SQL editor runs with
  elevated rights: insert the matching `portal_users` row only after the auth
  user exists, and copy its UUID exactly. Use `role = 'owner'` and
  `is_active = true`. For local development only,
  `supabase/scripts/seed_local_owner.ps1` creates `owner@wafra.local`; run it
  after each `supabase db reset`. It reads the password from
  `WAFRA_LOCAL_OWNER_PASSWORD` (see `.env.example`), which is never committed.

### 2.6 PII access rules

- `profiles.phone_e164` is personal data. The approvals queue returns a masked
  phone (`01•••••••••`). The full number requires `approvals.reveal_contact`, a
  written reason, and writes `approval.contact_revealed` to the audit log.
- The directory page shows the pharmacy’s business phone and address, plus a
  count of bound pharmacists. It does not show pharmacist names or phones.
- The dashboard and exports never include phone numbers, `reporter_id`,
  `pharmacy_disputes.note`, push tokens, saved lists or barcode links.
- Audit `before`/`after` snapshots are redacted before insert. They may contain
  pharmacy business data and curation values, but not patient or staff PII.

---

## 3. Backend model

### 3.1 Existing tables used

These tables already exist in `docs/BACKEND_PLAN.md`. The portal adds **no
columns and no policy changes** to them; it only adds read indexes where noted
in §3.5.

| Table | Portal use | Access |
| --- | --- | --- |
| `pharmacies` | Directory master data; approvals pharmacy picker; dashboard | Read/write via directory functions; read-only elsewhere |
| `profiles` | Approvals role/verification state; directory bound-pharmacist count; dashboard counts | Read via security-definer functions; the only portal write is the approval decision, which follows the existing operator SQL |
| `pharmacy_hours` | Directory hours editor | Read/write via directory functions |
| `pharmacy_stock_updates` | Directory “last update”; dashboard freshness | Read-only; the portal never inserts or edits stock |
| `pharmacy_disputes` | Dashboard aggregate counts only | Read-only counts; `reporter_id` and `note` are never selected |
| `alert_subscriptions` | Dashboard aggregate counts only | Read-only counts |
| `alert_events` | Dashboard aggregate counts only | Read-only counts; no `user_id` |
| `push_tokens` | Dashboard push-coverage count only | Read-only counts; no token |
| `saved_medicines`, `saved_pharmacies` | Not used | No portal access |
| `pharmacy_barcode_links` | Not used | No portal access |
| `auth.users` | Auth and portal-user administration | Supabase Auth Admin API only; never queried directly by portal RPCs |

The portal also does **not** read the device's local install id, recent
searches, barcode links or other device-only data. The backend receives a
pseudonymous `reporter_id` for disputes, but the portal only sees aggregate
counts and never selects it.

### 3.2 New tables

All new tables live in `public`, have RLS enabled, and are read and written only
through security-definer functions (or the service role for ingestion/workers).
Direct `select`/`insert`/`update`/`delete` grants are revoked from
`authenticated`.

#### 3.2.1 Portal identity and audit

| Table | Purpose | Key columns |
| --- | --- | --- |
| `portal_users` | Staff account, role and active flag | `id` → `auth.users`, `role portal_role`, `display_name`, `is_active`, `mfa_enrolled`, `created_by`, `last_seen_at` |
| `portal_role_permissions` | Seed table mapping roles to permissions | `role`, `permission` (primary key) |
| `portal_settings` | Owner-controlled server settings | `key`, `value jsonb`, `updated_by`, `updated_at` |
| `portal_audit_log` | Append-only action log | `id bigint identity`, `occurred_at`, `actor_id`, `actor_name`, `actor_role`, `action`, `entity_type`, `entity_id`, `before`, `after`, `request_id`, `note`, `outcome` |

#### 3.2.2 Approvals

| Table | Purpose | Key columns |
| --- | --- | --- |
| `pharmacist_verification_requests` | Auditable request to bind a pharmacist to a pharmacy | `id`, `profile_id`, `pharmacy_id`, `status`, `source` (`request` or `legacy`), `evidence_url`, `note`, `submitted_at`, `reviewed_by`, `reviewed_at`, `review_note` |

Statuses: `pending`, `needs_info`, `approved`, `rejected`, `withdrawn`. A
partial unique index allows at most one open request (`pending` or
`needs_info`) per profile.

#### 3.2.3 Catalogue snapshot

| Table | Purpose | Key columns |
| --- | --- | --- |
| `catalogue_builds` | One row per bundled catalog build | `catalog_data_version` (unique), `schema_version`, `built_at`, `source_dataset`, `source_license`, `row_count`, `db_size_bytes`, `manifest`, `checksum` |
| `catalogue_quality_metrics` | Metrics for a build | `build_id`, `metric_key`, `metric_value`, `denominator`, `share`, `measured`, `note` |
| `catalogue_medicines` | Read-only search/validation mirror of the bundled catalog | `build_id`, `medicine_id`, names, brand, form, strength, pack size, route, price, normalized search columns, `ingredient_key` |
| `catalogue_issues` | Triage queue for catalog problems | `build_id`, `medicine_id`, `issue_type`, `severity`, `status`, `assigned_to`, `note`, `resolved_in_build_id` |

The mirror is public drug data only. It is written by the build/CI pipeline with
the service role, never by a portal page.

`catalog_data_version` is `kCatalogDataVersion` (currently **3**);
`schema_version` is the SQLite schema version from
`assets/db/drugs_manifest.json` (currently **2**). The mirror column names follow
the source CSV (`commercial_name_en`, `commercial_name_ar`,
`scientific_name`); the build's SQLite columns `name_en`, `name_ar` and
`scientific` map to them during ingestion.

`ingredient_key` is the sorted, normalized active-ingredient set joined by `|`,
matching `EquivalenceOverrides._ingredientKey`; the portal uses it to validate
preferred groups against the same key the app uses.

#### 3.2.4 Curation and overrides

| Table | Purpose | Key columns |
| --- | --- | --- |
| `curation_proposals` | Draft/review/publish workflow for Rx and equivalence changes | `kind` (`rx_status` or `equivalence`), `status`, `title`, `rationale`, `base_release_id`, `proposed_by`, `reviewed_by`, `published_release_id` |
| `curation_proposal_items` | Typed items in a proposal | `proposal_id`, `item_type` (`rx_set`, `equivalence_exclude`, `equivalence_prefer`), `match_key`, `value jsonb`, `rationale`, `source_url`, `validation jsonb` |
| `curation_releases` | Immutable published bundles delivered to mobile | `bundle_version` (unique, monotonic), `schema_version`, `payload jsonb`, `payload_text`, `checksum`, `published_by`, `published_at` |

A release is never updated or deleted. A correction is a new, higher
`bundle_version`. Drafts are never readable through the mobile bundle function.

#### 3.2.5 Exports

| Table | Purpose | Key columns |
| --- | --- | --- |
| `portal_export_jobs` | Controlled export queue and history | `kind`, `status`, `requested_by`, `requested_by_role`, `requested_by_name`, `filters`, `row_count`, `storage_path`, `checksum`, `error_code`, `expires_at`, `downloaded_at`, `download_count` |

Export files live in the private Storage bucket `portal-exports`. There is no
public bucket and no direct Storage policy for portal users; downloads go
through a signed URL created by an Edge Function.

#### 3.2.6 Table relationships

```text
auth.users 1──1 portal_users
auth.users 1──* portal_audit_log (actor)
profiles   1──* pharmacist_verification_requests
pharmacies 1──* pharmacist_verification_requests
pharmacies 1──* pharmacy_hours
auth.users 1──* curation_proposals (proposed_by / reviewed_by)
curation_proposals 1──* curation_proposal_items
curation_proposals *──1 curation_releases (base / published)
catalogue_builds 1──* catalogue_quality_metrics
catalogue_builds 1──* catalogue_medicines
catalogue_builds 1──* catalogue_issues
auth.users 1──* portal_export_jobs
```

### 3.3 New database functions

Every function below is `security definer`, has `set search_path = public`, and
checks a permission with `portal_require_permission(...)`. Write functions also
call `portal_audit_write(...)` in the same transaction. Read-only functions are
`stable`; functions that write audit or other rows are `volatile`.

`p_request_id` is a client-generated idempotency key. A write function first
looks for an audit row with the same `request_id` and action; if found, it
returns the stored outcome instead of repeating the write. A partial unique
index on `portal_audit_log (request_id, action) where request_id is not null`
enforces this. Functions that edit an existing row (`portal_pharmacy_update`,
`portal_catalogue_issue_update`) also take `p_expected_updated_at` and raise
`stale_row` if the row changed since the client read it.

#### 3.3.1 Permissions, settings and audit

```text
portal_has_permission(p_permission text) returns boolean
portal_require_permission(p_permission text) returns void
portal_audit_guard() returns trigger
portal_audit_write(p_action text, p_entity_type text, p_entity_id text,
                   p_before jsonb, p_after jsonb, p_request_id uuid,
                   p_note text) returns bigint
portal_audit_search(p_actor_id uuid, p_action text, p_entity_type text,
                    p_entity_id text, p_from timestamptz, p_to timestamptz,
                    p_before_occurred_at timestamptz, p_before_id bigint,
                    p_limit int) returns setof public.portal_audit_log
portal_audit_detail(p_id bigint) returns public.portal_audit_log
portal_settings_get(p_key text) returns jsonb
portal_settings_set(p_key text, p_value jsonb, p_request_id uuid) returns void
```

`portal_settings_get` returns
`{ "key": text, "value": jsonb, "updated_at": timestamptz }`. The `updated_at`
value is the optimistic-concurrency token that `portal_settings_set` expects;
a settings form must send it back unchanged as `p_expected_updated_at`.

`portal_audit_write` is internal: execute is revoked from `public` and
`authenticated`. `portal_audit_guard` is the internal trigger that rejects
update/delete on `portal_audit_log` for client roles; it is not callable by
clients and permits only the service-role retention purge.
`portal_audit_search` and `portal_audit_detail` require `audit.read`.
`portal_settings_set` requires `settings.write`, accepts only the known keys
(`dashboard.min_group_size`, `export.retention_days`, `audit.retention_days`),
and enforces the floors: `dashboard.min_group_size >= 10`,
`export.retention_days >= 7`, `audit.retention_days >= 365`.
`dashboard.min_group_size` can only increase; a lower value is rejected. It
never accepts arbitrary JSON. `portal_users.mfa_enrolled` is an informational
snapshot maintained by a service-role auth hook or scheduled sync from
`auth.mfa_factors`; the `portal-user-admin` Edge Function refreshes it on admin
actions. Enforcement is the `aal2` claim, not this flag, so `portal_user_list`
never queries `auth.users`.

#### 3.3.2 Portal users

```text
portal_me() returns jsonb

portal_user_list(p_limit int, p_offset int)
  returns table (id uuid, display_name text, role public.portal_role,
                 is_active boolean, mfa_enrolled boolean, last_seen_at timestamptz)

portal_user_set_role(p_user_id uuid, p_role public.portal_role,
                     p_request_id uuid) returns void

portal_user_set_active(p_user_id uuid, p_active boolean,
                       p_request_id uuid) returns void
```

`portal_me` requires `portal.access` and returns the caller's own id, display
name, role, active flag, MFA flag and permission list; the portal shell uses it
to build navigation. It never returns another user's row. It refreshes
`last_seen_at` at most once per hour; this presence timestamp is not an audited
action.

`portal_user_list` requires `portal_users.read`. Role/active changes require
`portal_users.manage`; changing an owner or granting the owner role additionally
requires `portal_users.manage_owners`. The last active owner cannot be demoted or
deactivated, and nobody can deactivate themselves.

#### 3.3.3 Approvals

```text
portal_approvals_queue(p_status text, p_query text, p_limit int, p_offset int)
  returns table (profile_id uuid, request_id uuid, display_name text,
                 phone_masked text, pharmacy_id text, pharmacy_name text,
                 submitted_at timestamptz, status text, source text)

portal_approval_detail(p_profile_id uuid, p_reveal_reason text,
                       p_request_id uuid) returns jsonb

portal_approval_decide(p_profile_id uuid, p_decision text,
                       p_pharmacy_id text, p_note text,
                       p_request_id uuid) returns jsonb

portal_approval_request_info(p_profile_id uuid, p_note text,
                             p_request_id uuid) returns void
```

`p_decision` is `approve`, `reject` or `needs_info`. `p_pharmacy_id` is required
for `approve` and ignored for `reject`/`needs_info`. Approval only verifies an
existing `role = 'pharmacist'` profile; it never promotes a patient. It cannot
decide the caller’s own profile, and it refuses if the caller’s own profile is
bound to a pharmacy (`pharmacy_id is not null`) so a staff member cannot approve
a pharmacy they operate. The function locks the request/profile row, refuses a
request that is no longer open (`stale_request`), and refuses to rebind a
profile already verified at a different pharmacy
(`already_verified_elsewhere`). `portal_approval_detail` requires
`approvals.read`; a non-null `p_reveal_reason` additionally requires
`approvals.reveal_contact`.

`portal_approval_detail` returns a JSON object with exactly these keys.

| Path | JSON type | Notes |
| --- | --- | --- |
| `profile.id` | string (uuid) | |
| `profile.display_name` | string or null | |
| `profile.phone` | string or null | Full E.164 only with a reveal reason; otherwise masked |
| `profile.phone_masked` | string or null | Always masked |
| `profile.role` | string | `patient` or `pharmacist` |
| `profile.role_confirmed_at` | string (timestamptz) or null | |
| `profile.pharmacy_id` | string or null | |
| `profile.pharmacy_verified` | boolean | |
| `profile.pharmacy_verified_at` | string (timestamptz) or null | |
| `profile.created_at` | string (timestamptz) | |
| `profile.updated_at` | string (timestamptz) | |
| `requests[].id` | string (uuid) | |
| `requests[].profile_id` | string (uuid) | |
| `requests[].pharmacy_id` | string or null | |
| `requests[].pharmacy_name` | string or null | |
| `requests[].status` | string | `pending`, `needs_info`, `approved`, `rejected`, `withdrawn` |
| `requests[].source` | string | `request` or `legacy` |
| `requests[].evidence_url` | string or null | |
| `requests[].note` | string or null | |
| `requests[].submitted_at` | string (timestamptz) | |
| `requests[].reviewed_by` | string (uuid) or null | |
| `requests[].reviewed_at` | string (timestamptz) or null | |
| `requests[].review_note` | string or null | |
| `audit[].id` | number (bigint) | |
| `audit[].occurred_at` | string (timestamptz) | |
| `audit[].actor_id` | string (uuid) or null | |
| `audit[].actor_name` | string or null | |
| `audit[].actor_role` | string or null | `owner`, `admin`, `reviewer`, `curator`, `analyst` |
| `audit[].action` | string | |
| `audit[].entity_type` | string | |
| `audit[].entity_id` | string or null | |
| `audit[].before` | object (jsonb) or null | |
| `audit[].after` | object (jsonb) or null | |
| `audit[].note` | string or null | |
| `audit[].outcome` | string | `success` or `failure` |

`requests` is ordered by `submitted_at desc, id desc`. `audit` contains the
latest 50 `portal_audit_log` rows with `entity_type = 'profile'` and
`entity_id = profile_id`, ordered by `occurred_at desc, id desc`. `phone` is
the full E.164 value only when `p_reveal_reason` is non-null and the caller
holds `approvals.reveal_contact`; otherwise it equals `phone_masked`.

#### 3.3.4 Directory

```text
portal_directory_list(p_query text, p_limit int, p_offset int)
  returns table (pharmacy_id text, name text, name_ar text, address text,
                 phone text, latitude double precision, longitude double precision,
                 is_mock boolean, is_verified boolean, bound_pharmacists int,
                 last_stock_at timestamptz, hours_complete boolean,
                 updated_at timestamptz)

portal_directory_detail(p_pharmacy_id text) returns jsonb

portal_pharmacy_create(p_name text, p_name_ar text, p_address text,
                       p_address_ar text, p_phone text,
                       p_latitude double precision, p_longitude double precision,
                       p_request_id uuid) returns text

portal_pharmacy_update(p_pharmacy_id text, p_fields jsonb,
                       p_expected_updated_at timestamptz,
                       p_request_id uuid) returns void

portal_pharmacy_verify(p_pharmacy_id text, p_verified boolean,
                       p_reason text, p_request_id uuid) returns void

portal_pharmacy_hours_get(p_pharmacy_id text) returns jsonb

portal_pharmacy_hours_upsert(p_pharmacy_id text, p_days jsonb,
                             p_night_duty boolean,
                             p_request_id uuid) returns void
```

`portal_pharmacy_create` generates a `ph_<12 hex>` id. `p_fields` is a whitelist:
`name`, `name_ar`, `address`, `address_ar`, `phone`, `latitude`, `longitude`.
`is_mock` is not writable. `is_verified` is only writable through
`portal_pharmacy_verify` with `directory.verify`. `portal_pharmacy_update` fails
with `stale_row` when `p_expected_updated_at` does not match the current
`pharmacies.updated_at`. `portal_pharmacy_hours_upsert` writes
`updated_by = auth.uid()` and `updated_at = now()`; hours remain
last-write-wins.

#### 3.3.5 Catalogue

```text
portal_catalogue_builds(p_limit int)
  returns table (build_id uuid, catalog_data_version int, schema_version int,
                 built_at timestamptz, source_dataset text,
                 source_license text, row_count int, db_size_bytes bigint,
                 checksum text)

portal_catalogue_quality(p_build_id uuid)
  returns table (metric_key text, metric_value numeric, denominator numeric,
                 share numeric, measured boolean, note text)

portal_catalogue_search(p_query text, p_limit int, p_offset int)
  returns table (medicine_id text, commercial_name_en text,
                 commercial_name_ar text, scientific_name text, brand text,
                 form text, strength text, pack_size int, route text,
                 price_egp numeric)

portal_catalogue_issue_list(p_status text, p_issue_type text,
                            p_limit int, p_offset int)
  returns table (issue_id uuid, medicine_id text, issue_type text,
                 severity text, status text, assigned_to uuid,
                 assigned_to_name text, note text,
                 created_at timestamptz, updated_at timestamptz)

portal_catalogue_issue_create(p_build_id uuid, p_medicine_id text,
                              p_issue_type text, p_severity text,
                              p_note text, p_request_id uuid) returns uuid

portal_catalogue_issue_update(p_issue_id uuid, p_status text,
                              p_severity text, p_assigned_to uuid,
                              p_note text, p_resolved_in_build_id uuid,
                              p_expected_updated_at timestamptz,
                              p_request_id uuid) returns void
```

Create/update require `catalogue.triage`. Reads require `catalogue.read`. The
functions never write `catalogue_builds`, `catalogue_quality_metrics` or
`catalogue_medicines`; those are ingestion-only. `assigned_to_name` is a
display-name-only join to `portal_users`; it is not a staff directory and never
includes phone or email. `p_assigned_to` must be an active portal user, and
`p_expected_updated_at` makes the update fail with `stale_row` if the issue
changed since it was read.

#### 3.3.6 Curation and bundle delivery

```text
portal_curation_current_release() returns jsonb

portal_curation_proposal_create(p_kind text, p_title text, p_rationale text,
                                p_base_release_id uuid,
                                p_request_id uuid) returns uuid

portal_curation_item_upsert(p_proposal_id uuid, p_item_type text,
                            p_match_key text, p_value jsonb,
                            p_rationale text, p_source_url text,
                            p_request_id uuid) returns uuid

portal_curation_item_delete(p_item_id uuid, p_request_id uuid) returns void

portal_curation_proposal_submit(p_proposal_id uuid,
                                p_request_id uuid) returns void

portal_curation_proposal_withdraw(p_proposal_id uuid, p_note text,
                                  p_request_id uuid) returns void

portal_curation_proposal_review(p_proposal_id uuid, p_decision text,
                                p_note text, p_request_id uuid) returns void

portal_curation_publish(p_proposal_id uuid, p_notes text,
                        p_request_id uuid) returns public.curation_releases

portal_curation_diff(p_proposal_id uuid) returns jsonb

portal_curation_history(p_kind text, p_limit int, p_offset int)
  returns table (proposal_id uuid, title text, status text, proposed_by uuid,
                 proposed_by_name text, reviewed_by uuid,
                 reviewed_by_name text, bundle_version int,
                 created_at timestamptz, updated_at timestamptz)

portal_validate_curation_item(p_kind text, p_item_type text,
                              p_match_key text, p_value jsonb) returns jsonb

curation_bundle(p_client_version int default null)
  returns table (bundle_version int, schema_version int, checksum text,
                 published_at timestamptz, payload_text text,
                 up_to_date boolean)
```

`curation_bundle` is granted to `anon` and `authenticated`; it is the only
function granted to `anon`. It returns published public curation data only. All
other curation functions require the matching `rx.*` or `equivalence.*`
permission. `portal_curation_publish` takes a transaction-level advisory lock
and refuses a stale `base_release_id`.

#### 3.3.7 Dashboard

```text
portal_dashboard_summary(p_from date, p_to date) returns jsonb

portal_dashboard_timeseries(p_metric text, p_from date, p_to date,
                            p_bucket text default 'day')
  returns table (bucket_start date, value numeric, numerator numeric,
                 denominator numeric, coverage_pct numeric,
                 suppressed boolean, suppressed_groups int)

portal_dashboard_coverage()
  returns table (source text, latest_at timestamptz, row_count bigint,
                 eligible_count bigint, coverage_pct numeric, note text)

portal_dashboard_pharmacy_table(p_limit int, p_offset int)
  returns table (pharmacy_id text, name text, is_verified boolean,
                 last_stock_at timestamptz, active_pairs int,
                 hours_complete boolean)
```

All dashboard functions require `dashboard.read` and enforce the rules in §7.
`portal_dashboard_pharmacy_table` returns operational metrics only; it never
returns patient-derived counts per pharmacy.

#### 3.3.8 Export

```text
portal_export_request(p_kind text, p_filters jsonb,
                      p_request_id uuid) returns uuid

portal_export_list(p_limit int, p_offset int)
  returns table (job_id uuid, kind text, status text, requested_by_name text,
                 row_count int, created_at timestamptz, completed_at timestamptz,
                 expires_at timestamptz, error_code text)

portal_export_cancel(p_job_id uuid, p_request_id uuid) returns void

portal_export_authorize(p_job_id uuid, p_request_id uuid)
  returns table (storage_path text, checksum text)
```

`portal_export_request` requires `export.request` and validates the kind against
the caller’s role. `portal_export_cancel` requires `export.request` and
ownership (or admin/owner), and refuses a job that is already ready or
downloaded. `portal_export_authorize` requires `export.download`, checks
ownership (or admin/owner), refuses expired/failed jobs, and writes
`export.downloaded`. The actual signed URL is created by the
`portal-export-download` Edge Function.

#### 3.3.9 Audit export

```text
portal_audit_export(p_filters jsonb, p_request_id uuid) returns uuid
```

Requires `audit.read` and `export.audit`; creates an `audit_csv` export job.

### 3.4 Edge Functions

These run server-side with the service role. The browser never receives the
service-role key.

| Function | Purpose | Trigger |
| --- | --- | --- |
| `portal-invite-user` | Invite a Supabase Auth user, set the initial `portal_users` row, send the invite email | Owner/admin action |
| `portal-user-admin` | Deactivate/reactivate a user, revoke sessions, resend invite | Owner/admin action |
| `portal-export-worker` | Process queued export jobs, write CSV/JSON to the private bucket, set `ready`/`failed` | Scheduled every minute or `pg_net` webhook |
| `portal-export-download` | Check `portal_export_authorize`, create a 5-minute signed URL, return it | User download action |
| `portal-export-purge` | Delete expired export objects and mark jobs `expired` | Scheduled daily |
| `curation-bundle` (optional) | ETag/304 wrapper around `curation_bundle` for CDN-friendly caching | Mobile startup fetch |

The existing `verify-pharmacy` Edge Function from `docs/BACKEND_PLAN.md` §5 is
superseded by `portal_approval_decide` once the portal is live. In production it
should be disabled or restricted to a break-glass service-role path with the
same audit and four-eyes rules; it must not remain an unaudited parallel way to
verify pharmacists.

The mobile app can call the `curation_bundle` RPC directly; the optional Edge
Function only adds HTTP caching headers. No patient data is sent to any of
these functions.

### 3.5 RLS, grants and function safety

- Enable RLS on every new table.
- Portal users have no direct `select`/`insert`/`update`/`delete` grants on
  portal tables; all reads and writes go through the security-definer functions
  above. RLS is enabled with deny-by-default policies as a backstop.
- `portal_has_permission` is `security definer`, `stable`, and reads
  `portal_users` + `portal_role_permissions`. It returns false for missing,
  inactive or unauthenticated users.
- `portal_require_permission` also requires `auth.jwt()->>'aal' = 'aal2'` for
  all portal permissions. An unenrolled user can only reach the MFA enrolment
  screen.
- `curation_bundle` is granted to `anon` and `authenticated`; it is the only
  function granted to `anon`. It selects only `curation_releases` and returns no
  personal data. Portal functions are granted to `authenticated` but each one
  calls `portal_require_permission`.
- `portal_audit_write` has execute revoked from `public` and `authenticated`.
  Only security-definer functions owned by `portal_owner` can call it.
- Function owner `portal_owner` is a dedicated role with the minimum table
  privileges needed; it is not a superuser and cannot bypass RLS on tables it
  does not own.
- No dynamic SQL in security-definer functions. All identifiers are static;
  `p_fields`/`p_filters` are validated against whitelists.
- The idempotency guard is a unique index on `portal_audit_log (request_id,
  action) where request_id is not null` (see §3.3).
- Add these indexes (performance only, no behaviour change):
  - `profiles (role, pharmacy_verified)` partial where `role = 'pharmacist'`.
  - `pharmacist_verification_requests (status, submitted_at)`.
  - `pharmacy_stock_updates (reported_at desc)`.
  - `pharmacy_disputes (reported_at desc) where resolved_at is null`.
  - `alert_events (fired_at desc)`.
  - `portal_audit_log (occurred_at desc)`, `(actor_id, occurred_at desc)`,
    `(entity_type, entity_id, occurred_at desc)`, `(action, occurred_at desc)`.
  - `pharmacies` trigram indexes on `name`, `name_ar`, `address`.
  - `catalogue_medicines` trigram indexes on `brand_norm`, `scientific_norm`,
    `search_text`; `catalogue_issues (status, severity)`.
  - `curation_proposals (kind, status, created_at desc)`.
  - `portal_export_jobs (requested_by, created_at desc)`, `(status, created_at)`.

### 3.6 Migration order

The existing migrations `0001`–`0015` are unchanged. Add:

| # | File | Contents |
| --- | --- | --- |
| 16 | `0016_portal_roles_audit.sql` | `portal_role` enum, `portal_users`, `portal_role_permissions`, `portal_settings`, `portal_audit_log`, permission/audit helpers, seeds |
| 17 | `0017_verification_requests.sql` | `verification_request_status` enum, `pharmacist_verification_requests`, approval functions |
| 18 | `0018_catalogue_snapshot.sql` | `catalogue_builds`, `catalogue_quality_metrics`, `catalogue_medicines`, `catalogue_issues`, catalogue functions; enables `pg_trgm` |
| 19 | `0019_curation.sql` | `curation_proposals`, `curation_proposal_items`, `curation_releases`, validation/publish/bundle functions |
| 20 | `0020_exports.sql` | `portal_export_jobs`, export functions, private bucket policies |
| 21 | `0021_dashboard.sql` | dashboard functions, settings defaults, aggregate and directory search indexes |
| 22 | `0022_portal_grants.sql` | final RLS policies, grants, revokes, function ownership |
| 23 | `0023_portal_seed_dev.sql` | dev/staging portal users and sample data only; never production |

Run in order on a fresh project and test an upgrade from `0015`. The curation
baseline import (bundled JSON → release version 2) is a one-time owner action
after the migrations, not a migration.

---

## 4. Pages

Each page below lists its purpose, access, reads/writes, backend functions,
rules, states and audit events. The consolidated page → backend matrix is in
§5.

### 4.1 Approvals

**Purpose.** Review pharmacist verification requests and bind an existing
pharmacist account to exactly one pharmacy. This replaces the manual operator
SQL in `docs/BACKEND_PLAN.md` §3.3 with an auditable workflow.

**Who can use it.** `approvals.read` (reviewer, curator, admin, owner);
`approvals.decide` (reviewer, admin, owner); `approvals.reveal_contact`
(reviewer, admin, owner).

**What it shows.**
- Queue tabs: Pending, Needs info, Decided. Search by masked phone, display
  name or pharmacy.
- Row: display name, masked phone, requested pharmacy, submitted time, status,
  evidence link, source (`request` or `legacy`) and age.
- Detail: profile role and `role_confirmed_at`, current pharmacy binding,
  request history, evidence, previous decisions and audit trail.
- Legacy rows: `profiles` with `role = 'pharmacist'`,
  `pharmacy_verified = false` and no open request. They appear with a “legacy”
  badge so the queue is usable immediately after migration.

**Actions.**
- **Approve:** choose/confirm the pharmacy, optional note. The function mirrors
  the existing operator SQL except that it does not change `role` (it must
  already be `pharmacist`): `pharmacy_id` is set, `pharmacy_verified = true`,
  `pharmacy_verified_at = now()`, and `pharmacy_verified_by = auth.uid()`. For a
  legacy row with no request, the function inserts an approved request row
  (`source = 'legacy'`) so the history is complete.
- **Reject:** reason required; status `rejected`. For a legacy row, creates a
  rejected request with `source = 'legacy'`.
- **Request info:** status `needs_info`, note required; the request stays in
  the queue. For a legacy row, creates a `needs_info` request with
  `source = 'legacy'`.
- **Reveal contact:** requires a written reason, returns the full phone and
  writes `approval.contact_revealed`.

**Backend.**
- Reads: `pharmacist_verification_requests`, `profiles`, `pharmacies`,
  `portal_audit_log`.
- Writes: `pharmacist_verification_requests`, `profiles`, `portal_audit_log`.
- Functions: `portal_approvals_queue`, `portal_approval_detail`,
  `portal_approval_decide`, `portal_approval_request_info`.

**Rules.**
- The portal never changes a patient to a pharmacist. The profile must already
  have `role = 'pharmacist'` and `role_confirmed_at is not null`; otherwise the
  function raises `role_not_claimed`. This preserves the one-time `claim_role`
  rule.
- A reviewer cannot decide their own profile/request
  (`profile_id <> auth.uid()`). The function also refuses if the caller’s own
  profile is bound to a pharmacy, so portal accounts cannot approve a pharmacy
  they operate.
- The pharmacy must exist. `pharmacy_verified = true` without a binding would
  violate the existing `verified_pharmacy_requires_binding` check.
- If the profile is already `pharmacy_verified` and bound to a different
  pharmacy, the function refuses (`already_verified_elsewhere`). Rebinding a
  verified pharmacist is a separate, audited flow and is not in the MVP.
- Approval does not create or change stock, disputes, alerts or rankings.
- The MVP does not send SMS/email. The app sees verification on its next
  profile fetch. A notification outbox is a later item.

**States.** Loading skeleton; empty queue; search no-results; permission denied;
stale row (another reviewer already decided); error with retry.

**Audit events.** `approval.approved`, `approval.rejected`,
`approval.info_requested`, `approval.contact_revealed` (with reason).

### 4.2 Directory

**Purpose.** Maintain pharmacy master data and opening hours.

**Who can use it.** `directory.read` (all roles); `directory.write` (admin,
owner); `directory.verify` (admin, owner).

**What it shows.**
- Searchable table: id, name/name_ar, address, phone, coordinates, verified
  badge, mock badge, bound pharmacist count, last stock update, hours
  completeness, updated_at.
- Detail tabs: Profile, Hours, Activity.
- Profile: name, Arabic name, address, Arabic address, phone, latitude,
  longitude, `is_mock` (read-only), `is_verified`, timestamps.
- Hours: seven-day editor with open/close/24h/closed per day, plus the
  night-duty toggle.
- Activity: last stock update, last hours edit, recent directory audit events.
  No stock rows, no disputes, no patient data.

**Actions.**
- **Create pharmacy:** id is generated as `ph_<12 hex>` and immutable; name,
  address, phone and coordinates are required; Arabic fields are optional.
- **Edit** name, Arabic name, address, Arabic address, phone, latitude and
  longitude.
- **Edit hours:** the server re-validates the same shape as
  `OpeningHours.validate()`: seven entries, no equal open/close, no overlaps,
  not all closed unless the “closed all week” box is explicitly confirmed.
- **Verify/unverify:** separate permission, reason required. `is_verified` is a
  trust flag; it is not part of `rankStockEntries` today.
- **No delete or archive in the MVP.** A future deactivate action needs a
  separate safety review because mobile must hide inactive pharmacies.

**Backend.**
- Reads: `pharmacies`, `pharmacy_hours`, `profiles` (count only),
  `pharmacy_stock_updates` (last update only), `portal_audit_log`.
- Writes: `pharmacies`, `pharmacy_hours`, `portal_audit_log`.
- Functions: `portal_directory_list`, `portal_directory_detail`,
  `portal_pharmacy_create`, `portal_pharmacy_update`,
  `portal_pharmacy_verify`, `portal_pharmacy_hours_get`,
  `portal_pharmacy_hours_upsert`.

**Rules.**
- The portal does not edit stock, disputes, alerts or barcode links.
- `is_mock` is seed-only and read-only in the portal.
- Editing location or hours changes the **inputs** to the existing ranking
  formula (distance, open-now), not the formula or weights.
- Hours last-write-wins. The detail shows whether the last edit came from the
  mobile pharmacist editor or the portal, and when; it does not show the
  pharmacist's name or phone. A warning appears if a pharmacist edited within
  24 hours.
- Duplicate name + address is a warning, not a hard block.

**States.** Loading; empty; no-results; validation errors; stale/conflict;
permission denied; save success with audit id.

**Audit events.** `pharmacy.created`, `pharmacy.updated`, `pharmacy.verified`,
`pharmacy.hours_updated`; before/after JSON excludes pharmacist PII.

### 4.3 Catalogue quality

**Purpose.** Show the quality of the bundled medicine catalog and triage data
issues. The portal does **not** edit the catalog; fixes ship as a new
`drugs_v1.db` build.

**Who can use it.** `catalogue.read` (all roles); `catalogue.triage` (curator,
admin, owner).

**What it shows.**
- Build selector: `catalog_data_version`, `schema_version`, `built_at`, source,
  licence, row count, database size and checksum.
- Metric cards with value, denominator, share and a measured flag:
  - kept rows **25,066**;
  - rows without a scientific name **2,308** (**9.2%**);
  - rows with an unparsed strength **14,548** (**58.0%**);
  - rows with an unparsed form after route fallback **2,622** (**10.5%**);
  - rows whose form came from the route column **3,355** (**13.4%**);
  - rows with a price **25,066** (**100.0%**);
  - duplicate rows dropped **4**;
  - source rows **25,070**.
- Coverage: metrics reported / expected metric keys. Missing metrics show
  “not measured”, never zero.

For catalogue manifest `schemaVersion: 2`, the canonical metric keys are
`source_rows`, `kept_rows`, `duplicate_rows`, `rows_without_scientific`,
`strength_unparsed`, `form_unparsed_after_route`, `form_via_route`,
`price_present`, and `price_null`. `db_size_bytes` remains build metadata, not a
quality metric. The contract is versioned by `catalogue_builds.schema_version`;
add a new contract for a new schema and preserve previous rows for historical
builds. A metric is covered only when its key is expected, `measured` is true,
and `metric_value` is non-null. Missing, null-valued, or explicitly unmeasured
keys remain in the denominator and display “not measured”. Unknown extra keys
are accepted by ingestion but excluded from coverage. An unsupported schema
has no guessed denominator and reports coverage as unavailable.
- Medicine search over the read-only mirror.
- Issue queue: `open`, `triaged`, `resolved`, `wont_fix`; severity, assignee,
  note and resolved-in-build link.

**Actions.**
- Create an issue from a medicine row or manually.
- Triage: assign to self, change severity/status, add a note.
- Resolve or mark `wont_fix`; resolution may reference a future build.
- No catalog row editing and no rebuild trigger from the portal.

**Backend.**
- Reads: `catalogue_builds`, `catalogue_quality_metrics`,
  `catalogue_medicines`, `catalogue_issues`, `portal_audit_log`.
- Writes: `catalogue_issues`, `portal_audit_log`.
- Functions: `portal_catalogue_builds`, `portal_catalogue_quality`,
  `portal_catalogue_search`, `portal_catalogue_issue_list`,
  `portal_catalogue_issue_create`, `portal_catalogue_issue_update`.
- Ingestion: a CI/script step (`tool/upload_catalogue_snapshot`, design only)
  uses the service role to write builds, metrics and the mirror. It is not a
  portal page action.

**Rules.**
- The portal never edits `assets/db/drugs_v1.db`, `kCatalogDataVersion` or the
  build script.
- A fix requires a new build, a `kCatalogDataVersion` bump and an app release.
- Metrics are computed by the build pipeline from the same manifest/report as
  `docs/DATA_QUALITY.md`; the portal does not recompute from device data.
- The mirror contains public drug data only, never patient data.
- The portal cannot change search ranking or matching rules.

**States.** No build ingested (with ingestion instructions); stale build warning;
metric not measured; search no-results; issue conflict.

**Audit events.** `catalogue_issue.created`, `catalogue_issue.updated`,
`catalogue_issue.assigned`, `catalogue_issue.resolved`.

### 4.4 Prescription status

**Purpose.** Curate the OTC / prescription-only overrides that the app applies
to the bundled catalog. This is the server-side replacement for
`assets/mock/rx_overrides.json`.

**Who can use it.** `rx.read` (reviewer, curator, admin, owner); `rx.propose`
(reviewer, curator, admin, owner); `rx.review` (reviewer, admin, owner);
`rx.publish` (admin, owner).

**What it shows.**
- Current published bundle: version, published_at/by, checksum, counts of OTC
  and prescription-only entries, age.
- Proposal list: draft/submitted/approved/rejected/published/withdrawn,
  proposer, reviewer and age.
- Proposal editor: search the catalogue; add a brand prefix + status; add
  rationale and source URL; list items with validation badges; diff against the
  current release.
- Review panel: item diff, warnings/errors, approve/reject and note.
- History: releases and proposals.

**Actions.**
- Create a proposal pinned to the current release.
- Add/remove items only while `draft`.
- Submit; withdraw before review; review (approve/reject); publish approved.
- Import baseline from the bundled JSON (owner/admin, one-time) creates the
  first server release.

**Backend.**
- Reads: `curation_releases`, `curation_proposals`,
  `curation_proposal_items`, `catalogue_medicines`, `portal_audit_log`.
- Writes: `curation_proposals`, `curation_proposal_items`,
  `curation_releases`, `portal_audit_log`.
- Functions: `portal_curation_current_release`,
  `portal_curation_proposal_create`, `portal_curation_item_upsert`,
  `portal_curation_item_delete`, `portal_curation_proposal_submit`,
  `portal_curation_proposal_withdraw`, `portal_curation_proposal_review`,
  `portal_curation_publish`, `portal_curation_diff`,
  `portal_curation_history`, `portal_validate_curation_item`.

**Rules.**
- Prefix matching and longest-entry-wins stay exactly as
  `RxOverrides.statusFor`; the portal does not change the matching algorithm.
- Anything unlisted stays `RxStatus.unknown` and is never shown as OTC. The
  portal cannot add a default OTC status.
- A key cannot be in both `otc` and `prescription_only`. The publish validation
  blocks it. `RxOverrides.fromLists` would treat a duplicate as prescription-only
  (the safer assumption), but the portal does not rely on that fallback.
- Every item needs a rationale; prescription-only changes also need a source.
- Four-eyes: `proposed_by <> reviewed_by`; a curator cannot review/publish; an
  admin/owner cannot review their own proposal. The plan assumes four-eyes for
  Rx; §11 records the single-reviewer alternative.
- Publishing always creates a new bundle version and carries the current
  equivalence section forward. Releases are immutable.

**States.** No server release (bundled v1 active); draft; submitted; approved;
rejected; withdrawn; stale base; validation error; publish success.

**Audit events.** `rx.proposal_created`, `rx.item_upserted`, `rx.item_deleted`,
`rx.proposal_submitted`, `rx.proposal_withdrawn`, `rx.proposal_approved`,
`rx.proposal_rejected`, `rx.published`.

### 4.5 Equivalence review

**Purpose.** Propose and review exclusions and preferred brands for the exact
equivalence list. The exact matching rule itself is not editable here.

**Who can use it.** `equivalence.read` (reviewer, curator, admin, owner);
`equivalence.propose` (reviewer, curator, admin, owner);
`equivalence.review` (reviewer, admin, owner);
`equivalence.publish` (admin, owner).

**What it shows.**
- Current release: excluded brands/ingredients, preferred groups, version,
  checksum and age.
- Proposal editor: search by brand or ingredient; add an exclusion or a
  preference; choose an ingredient set from the catalogue; pick the preferred
  brand; add rationale/source.
- Validation panel: does the brand exist? Is it in the exact ingredient set?
  Are form/strength known? Is it also excluded? Does the preferred group have
  alternatives?
- Review panel: diff, warnings/errors, approve/reject and note.
- History.

**Actions.** Same lifecycle as prescription status: draft → submitted →
approved/rejected → published. A curator proposes; a reviewer reviews; an
admin/owner publishes.

**Backend.**
- Reads/writes: the same curation tables as §4.4, with
  `kind = 'equivalence'`.
- Functions: the same `portal_curation_*` family plus
  `portal_validate_curation_item` for `equivalence_exclude` and
  `equivalence_prefer`.

**Rules.**
- `MedicineMatching.exactAlternatives` is unchanged: identical ingredient set,
  overlapping form, overlapping normalized strength. The portal cannot add a
  near-equivalent, change form/strength matching or bypass the exact rule.
- `excluded` hides a brand or ingredient from alternatives; `preferred` only
  orders a brand within the exact set. A preferred brand must be in the exact
  ingredient set. If form/strength are unparsed, the item is a warning because
  the app may not show it.
- Excluding a brand removes it from any preferred group; excluding an
  ingredient removes preferred groups containing it. Contradictory items are
  blocking errors.
- Four-eyes as above. The reviewer sees the exact-set validation before
  approving.
- The portal cannot change `rankStockEntries`, ranking weights or the
  alternative card ordering outside the existing `preferred` input.

**States.** No server release; draft; submitted; approved; rejected; stale base;
validation warning/error; publish success.

**Audit events.** `equivalence.proposal_created`,
`equivalence.item_upserted`, `equivalence.item_deleted`,
`equivalence.proposal_submitted`, `equivalence.proposal_withdrawn`,
`equivalence.proposal_approved`, `equivalence.proposal_rejected`,
`equivalence.published`.

### 4.6 Dashboard

**Purpose.** Operational and clinical overview with anonymised aggregates.

**Who can use it.** `dashboard.read` (all roles).

**What it shows.**
- Date range: 7, 30 or 90 days; maximum 365 days.
- Cards: verification, stock freshness, disputes, alerts, catalogue quality,
  curation and portal activity.
- Each card: value or a suppressed marker, numerator/denominator and coverage
  (null when suppressed), window, `as_of`, suppressed-group count and minimum
  group size.
- Time series: daily buckets; suppressed buckets show a gap, not zero.
- Coverage table: per-source freshness and row counts.
- Per-pharmacy table: operational metrics only (last stock update, active
  pairs, hours completeness, verified flag). No patient-derived per-pharmacy
  counts.

**Actions.** Filters and date range only; no writes. Export is a separate page.

**Backend.**
- Reads: `pharmacies`, `profiles`, `pharmacy_stock_updates`,
  `pharmacy_disputes`, `alert_subscriptions`, `alert_events`, `push_tokens`,
  `catalogue_builds`, `catalogue_quality_metrics`, `curation_releases`,
  `curation_proposals`, `portal_audit_log`, `portal_settings`.
- Writes: none.
- Functions: `portal_dashboard_summary`, `portal_dashboard_timeseries`,
  `portal_dashboard_coverage`, `portal_dashboard_pharmacy_table`.

**Rules.**
- Minimum group size **10** for patient/install-derived metrics; suppress 1–9;
  no drill-down below 10.
- Every unsuppressed card shows coverage; a suppressed patient-derived card
  shows “coverage suppressed” and no exact numerator or denominator. No metric
  is shown without a denominator definition.
- No patient identifiers, free-text notes, reporter ids, phone numbers, exact
  coordinates or timestamps finer than a day.
- No cross-filter that can isolate a group smaller than 10.
- Operational metrics (stock updates, verification, catalogue, curation) are
  not patient-derived and may be shown at pharmacy level; patient-derived
  metrics are aggregate-only.
- See §7 for the full rule set.

**States.** Loading; no data; low-coverage badge; suppressed cells; stale-data
badge; error with retry.

**Audit events.** `dashboard.exported` only (through an export job). Per-view
logging is not required and would add noise.

### 4.7 Export

**Purpose.** Produce controlled CSV/JSON extracts without exposing patient-level
data.

**Who can use it.** `export.request` and `export.download` (analyst, admin,
owner); `export.audit` (admin, owner) for audit exports.

**Export kinds.**

| Kind | Contents | Allowed roles |
| --- | --- | --- |
| `directory_csv` | Pharmacies + hours; no pharmacist PII | analyst, admin, owner |
| `catalogue_quality_csv` | Build metrics + issue list | analyst, admin, owner |
| `curation_bundle_json` | Current published bundle (public data) | analyst, admin, owner |
| `dashboard_csv` | k-compliant aggregate cards/time series with coverage | analyst, admin, owner |
| `audit_csv` | Portal audit rows; no secrets/PII | admin, owner |

**Not exportable.** `pharmacy_disputes` rows, `reporter_id`,
`profiles.phone_e164`, push tokens, saved lists, alert subscriptions with user
ids, barcode links, raw stock rows with `created_by`, and any patient-level
data.

**Flow.**
1. Request with kind + filters; the server validates permission and rate limit.
2. Job is queued in `portal_export_jobs`; audit `export.requested`.
3. `portal-export-worker` (service role) builds the file in the private
   `portal-exports` bucket, sets `ready`, row count, checksum and `expires_at`.
4. `portal-export-download` checks permission and returns a 5-minute signed
   URL; audit `export.downloaded`.
5. `portal-export-purge` deletes files after 7 days and marks `expired`.

**Backend.**
- Reads: `portal_export_jobs`, source tables, `portal_audit_log`.
- Writes: `portal_export_jobs`, `portal_audit_log`, Storage objects.
- Functions: `portal_export_request`, `portal_export_list`,
  `portal_export_cancel`, `portal_export_authorize`.
- Edge Functions: `portal-export-worker`, `portal-export-download`,
  `portal-export-purge`.

**Rules.**
- Maximum 100,000 rows per job; maximum 5 jobs per user per 24 hours; one
  running job per user.
- CSV: RFC 4180 quoting, UTF-8 BOM, formula-injection protection (prefix `=`,
  `+`, `-`, `@`, tab or CR with `'`).
- No service role in the browser; the worker is server-side only.
- Files are private; only signed URLs; no public bucket.
- Every request, download and cancel is audited.
- Dashboard exports pass the same k rule as the dashboard.
- Export files never contain patient-level rows, even if a filter would allow
  it.

**States.** Queued; running; ready; failed (error code); expired; cancelled;
download link expired.

**Audit events.** `export.requested`, `export.ready`, `export.failed`,
`export.downloaded`, `export.cancelled`, `export.expired`.

### 4.8 Audit log

**Purpose.** Read-only, append-only record of portal actions.

**Who can use it.** `audit.read` (admin, owner).

**What it shows.**
- Filters: actor, action, entity type/id, date range and outcome.
- Keyset-paginated table: occurred_at, actor (display name + role), action,
  entity, request id and note.
- Detail: before/after JSON diff; redacted fields are marked.

**Actions.** Search, view detail and export (through an export job). No
edit/delete.

**Backend.**
- Reads: `portal_audit_log`, `portal_users`.
- Writes: none (system functions append).
- Functions: `portal_audit_search`, `portal_audit_detail`,
  `portal_audit_export`.

**Rules.**
- Append-only: update/delete are revoked and blocked by
  `portal_audit_guard()` for client roles; the service-role retention purge is
  the only delete path.
- No raw IP addresses, tokens, phone numbers, reporter ids, dispute notes or
  file contents in audit rows.
- Actor id, name and role snapshots; if the user is deleted, `actor_id` becomes
  null but the name/role snapshot remains.
- Retention: 365 days. A service-role purge writes `audit.retention_purged`
  with the deleted count, then deletes older rows.
- Export requires `audit.read` + `export.audit`; no patient data.
- Hash-chain tamper evidence is a later hardening item, not required for the
  MVP.

**States.** Loading; no results; detail not found; permission denied; export
queued.

**Audit events.** The audit log itself records `audit.retention_purged`;
reading the log is not audited per row.

### 4.9 Supporting screen: portal users and settings

This is not one of the eight required pages, but the portal cannot operate
without it.

- List portal users: display name, role, active, MFA status and last seen.
- Invite a user (Edge Function `portal-invite-user`): email + role; sends the
  Supabase invite and inserts the `portal_users` row.
- Change role: an owner can change any role; an admin can change
  reviewer/curator/analyst only. Owner changes require
  `portal_users.manage_owners`; the last active owner cannot be demoted or
  deactivated.
- Deactivate/reactivate; no self-deactivation; deactivation revokes sessions.
- Settings (owner only): `dashboard.min_group_size` (minimum 10),
  `export.retention_days` (minimum 7), `audit.retention_days` (minimum 365).
  - Reads use `portal_settings_get`, which returns `{ key, value, updated_at }`;
    the form sends `updated_at` back as `p_expected_updated_at`.
- Every change is audited.

**Backend.**
- Reads: `portal_users`, `portal_role_permissions`, `portal_settings`,
  `portal_audit_log`.
- Writes: `portal_users`, `portal_settings`, `portal_audit_log`.
- Functions: `portal_me`, `portal_user_list`, `portal_user_set_role`,
  `portal_user_set_active`, `portal_settings_get`, `portal_settings_set`.
- Edge Functions: `portal-invite-user`, `portal-user-admin`.

---

## 5. Page → backend dependency matrix

This is the quick reference for “which backend tables and database functions
does each page need?”. The per-page sections above add the rules and states.

| Page | Primary reads | Primary writes | Database functions | Edge Functions |
| --- | --- | --- | --- | --- |
| **Approvals** | `pharmacist_verification_requests`, `profiles`, `pharmacies`, `portal_audit_log` | `pharmacist_verification_requests`, `profiles`, `portal_audit_log` | `portal_approvals_queue`, `portal_approval_detail`, `portal_approval_decide`, `portal_approval_request_info` | — |
| **Directory** | `pharmacies`, `pharmacy_hours`, `profiles` (count), `pharmacy_stock_updates` (last), `portal_audit_log` | `pharmacies`, `pharmacy_hours`, `portal_audit_log` | `portal_directory_list`, `portal_directory_detail`, `portal_pharmacy_create`, `portal_pharmacy_update`, `portal_pharmacy_verify`, `portal_pharmacy_hours_get`, `portal_pharmacy_hours_upsert` | — |
| **Catalogue quality** | `catalogue_builds`, `catalogue_quality_metrics`, `catalogue_medicines`, `catalogue_issues`, `portal_audit_log` | `catalogue_issues`, `portal_audit_log` (ingestion writes builds/metrics/mirror via service role) | `portal_catalogue_builds`, `portal_catalogue_quality`, `portal_catalogue_search`, `portal_catalogue_issue_list`, `portal_catalogue_issue_create`, `portal_catalogue_issue_update` | — (CI ingestion script) |
| **Prescription status** | `curation_releases`, `curation_proposals`, `curation_proposal_items`, `catalogue_medicines`, `portal_audit_log` | `curation_proposals`, `curation_proposal_items`, `curation_releases`, `portal_audit_log` | `portal_curation_current_release`, `portal_curation_proposal_create`, `portal_curation_item_upsert`, `portal_curation_item_delete`, `portal_curation_proposal_submit`, `portal_curation_proposal_withdraw`, `portal_curation_proposal_review`, `portal_curation_publish`, `portal_curation_diff`, `portal_curation_history`, `portal_validate_curation_item` | — (optional `curation-bundle`) |
| **Equivalence review** | Same curation tables, `kind = 'equivalence'`; `catalogue_medicines`; `portal_audit_log` | Same curation tables, `kind = 'equivalence'`; `portal_audit_log` | Same `portal_curation_*` family; `portal_validate_curation_item` | — (optional `curation-bundle`) |
| **Dashboard** | `pharmacies`, `profiles`, `pharmacy_stock_updates`, `pharmacy_disputes`, `alert_subscriptions`, `alert_events`, `push_tokens`, `catalogue_builds`, `catalogue_quality_metrics`, `curation_releases`, `curation_proposals`, `portal_audit_log`, `portal_settings` | None | `portal_dashboard_summary`, `portal_dashboard_timeseries`, `portal_dashboard_coverage`, `portal_dashboard_pharmacy_table` | — |
| **Export** | `portal_export_jobs`, source tables, `portal_audit_log` | `portal_export_jobs`, `portal_audit_log`, Storage objects | `portal_export_request`, `portal_export_list`, `portal_export_cancel`, `portal_export_authorize` | `portal-export-worker`, `portal-export-download`, `portal-export-purge` |
| **Audit log** | `portal_audit_log`, `portal_users` | None (system functions append) | `portal_audit_search`, `portal_audit_detail`, `portal_audit_export` | — |
| **Portal users / settings** (supporting) | `portal_users`, `portal_role_permissions`, `portal_settings`, `portal_audit_log` | `portal_users`, `portal_settings`, `portal_audit_log` | `portal_me`, `portal_user_list`, `portal_user_set_role`, `portal_user_set_active`, `portal_settings_get`, `portal_settings_set` | `portal-invite-user`, `portal-user-admin` |

### 5.1 Existing functions that stay unchanged

The portal does not modify these. It may call their rules by copying the same
validation in a portal function, but the originals remain the mobile source of
truth:

- `handle_new_user`
- `claim_role`
- `clamp_stock_reported_at`
- `resolve_disputes_after_confirmed_update`
- `stock_candidates`
- `pharmacy_stock_listing`
- `touch_updated_at`
- `jwt_role`
- `is_verified_pharmacist`
- `owns_pharmacy`

In particular, the portal does not call `claim_role` to promote a patient. It
does not call `stock_candidates` or `pharmacy_stock_listing` for write paths,
and it never inserts into `pharmacy_stock_updates`.

---

## 6. How overrides reach the mobile app

### 6.1 One versioned bundle, two sections

The app needs both the prescription-status overrides and the equivalence
overrides. They are delivered as **one bundle** so that:

- a single fetch updates both sections atomically;
- one version and one checksum describe the whole curation state;
- the app has one cache file and one fallback path;
- the portal cannot publish half a change.

The bundle embeds the existing JSON shapes as sub-objects, so
`RxOverrides.parse(...)` and `EquivalenceOverrides.parse(...)` keep working
unchanged. The app only needs a new bundle loader/cache around them.

### 6.2 Versioned table

`public.curation_releases` is the versioned table:

```text
id             uuid
bundle_version integer unique, monotonic
schema_version integer
payload        jsonb
payload_text   text          -- exact JSON returned to the app
checksum       text          -- sha256(payload_text)
published_by   uuid
published_at   timestamptz
notes          text
```

Rules:

- The bundled assets are **version 1**. The first server release is
  **version 2**.
- `bundle_version` is unique and strictly increasing. A correction publishes a
  new, higher version; old rows are never updated or deleted.
- A release is immutable. There is no “edit release” path.
- `curation_bundle(p_client_version)` returns the latest published release. If
  the client is current or newer, `payload_text` is null and `up_to_date` is
  true.
- Only published releases are visible. Drafts and rejected proposals never
  appear in `curation_bundle`.
- Staging and production have separate Supabase projects and separate version
  sequences.

### 6.3 Bundle schema (schema version 1)

```json
{
  "bundle_version": 2,
  "schema_version": 1,
  "published_at": "2026-11-07T12:00:00Z",
  "rx_overrides": {
    "version": 2,
    "otc": ["PANADOL", "ADOL", "SEDOMOL"],
    "prescription_only": ["AUGMENTIN", "ZITHROMAX"],
    "note": "Optional human-readable note; parsers ignore it."
  },
  "equivalence_overrides": {
    "version": 2,
    "excluded": ["NAN MILK", "SIMILAC MILK", "BISKI KREM"],
    "preferred": [
      {
        "ingredients": ["AMOXICILLIN", "CLAVULANIC ACID"],
        "brand": "AUGMENTIN"
      }
    ],
    "note": "Optional human-readable note; parsers ignore it."
  }
}
```

- `payload_text` is the exact JSON string. The checksum is SHA-256 over that
  string, so the app verifies the bytes before parsing.
- The `version` fields inside each section equal `bundle_version`. They are
  informational; the app uses the top-level version for ordering.
- Unknown keys are ignored for forward compatibility.
- The bundle cannot contain stock, alerts, patient data, ranking weights or
  executable content.

### 6.4 Publish pipeline

1. A proposal is approved by a reviewer other than its proposer.
2. An admin/owner calls `portal_curation_publish`.
3. The function takes a transaction-level advisory lock.
4. It checks that `base_release_id` is still the current release. If not, it
   raises `stale_base`; the proposer must create a new proposal from the current
   version.
5. It applies the proposal items to the current payload:
   - `rx_set` moves the normalized key to `otc` or `prescription_only` and
     removes it from the other list;
   - `equivalence_exclude` adds to `excluded` and removes matching preferred
     groups/brands;
   - `equivalence_prefer` upserts the preferred group for the ingredient key.
6. It validates the whole payload:
   - no key in both OTC and prescription-only;
   - no preferred brand that is also excluded;
   - no empty ingredient sets or brands;
   - no duplicate keys;
   - `bundle_version = current + 1`;
   - `schema_version = 1`.
7. It computes `payload_text` and `checksum`, inserts the release, marks the
   proposal `published`, and writes `rx.published` or `equivalence.published`
   according to the proposal kind.
8. The app picks up the new version on its next fetch.

The one-time baseline import reads the two bundled JSON files, validates them
and creates release version 2. It is an owner/admin action with its own audit
event. It is not a migration, so the baseline can be reviewed before it is
published.

### 6.5 Startup fetch sequence

1. **Load bundled data first.** The app loads
   `assets/mock/rx_overrides.json` and
   `assets/mock/equivalence_overrides.json` exactly as today. The UI never
   blocks on the network.
2. **Load the cache.** Read
   `<app-support>/curation_bundle_v1.json` and its `.meta` file. Validate
   checksum, schema version and `bundle_version`. If valid and newer than the
   bundled version, use it in memory.
3. **Fetch asynchronously.** After the first frame (or on resume if the last
   check was more than 24 hours ago), call
   `curation_bundle(currentBundleVersion)` with a 3-second timeout. Send only
   the current `bundle_version` and the public anon key. Standard HTTP client
   headers (app version, platform) may accompany the request but are not
   function inputs. No patient id, install id, phone number, location or saved
   data is sent.
4. **Up-to-date response.** If `up_to_date` is true, do nothing.
5. **Newer response.** Validate the whole bundle, verify the checksum, write it
   atomically (temp file + flush + rename), update the `.meta` file and swap the
   in-memory overrides.
6. **Failure.** On timeout, network error, HTTP error, checksum mismatch,
   invalid JSON or unsupported schema, keep the current data. Retry on the next
   cold start or after 24 hours; use exponential backoff (1 h, 6 h, 24 h) with
   jitter for repeated failures. Never show a blocking error.
7. **Older response.** If `bundle_version <= current`, ignore it.
8. **Corrupt cache.** Delete the cache file, fall back to the bundled assets
   and retry on the next launch.

### 6.6 Precedence and offline fallback

```text
valid fetched/cached bundle  >  bundled assets
```

- The bundled assets are the final fallback and are never removed from the APK.
- Within a bundle, **both** sections must validate. If one section is invalid,
  reject the whole bundle and keep the previous data.
- The app never requires network access for prescription status or equivalence.
- The cache is not personal data. It survives sign-out and account changes;
  Android “Clear storage” or uninstall removes it.
- The app does not delete a valid cache just because a fetch failed.

### 6.7 Version compatibility

- `schema_version = 1` is the only supported version at launch. A higher
  schema version is ignored, not guessed.
- Additive optional fields are allowed; unknown keys are ignored.
- The server must bump `schema_version` before changing the meaning of an
  existing field.
- A dev build with a newer bundled version keeps the bundled data over an older
  server bundle.
- A release is never reused across environments; staging and production are
  separate projects.

### 6.8 Security and privacy

- HTTPS only; the bundle is public curation data and needs no user auth.
- Checksum protects against corruption and truncated responses. An Ed25519
  signature with a pinned public key is an optional later hardening step; it is
  not required for the MVP because the server is trusted and TLS is enforced.
- Maximum bundle size: 1 MB. Reject larger responses.
- Strict validation: top-level object, integer versions, string arrays,
  preferred entries with non-empty ingredients and brand, no duplicate keys, no
  OTC/prescription-only overlap.
- No patient data in the request or the bundle. Supabase access logs may
  include IP addresses; the privacy policy must disclose the backend before it
  is deployed.
- The bundle cannot change ranking, stock, alerts, saved lists or patient data.
  It only feeds the two existing override parsers.

### 6.9 Mobile integration points (design only)

This plan does not write app code. The future app change is:

- Add a `CurationBundleRepository` that returns
  `(RxOverrides rx, EquivalenceOverrides equivalence, int bundleVersion)`.
- Inject it into `SqliteCatalogRepository` (the `loadRx` seam) and replace the
  `equivalenceOverridesProvider` loader.
- Keep `RxOverrides.parse` and `EquivalenceOverrides.parse` unchanged.
- Keep `MedicineMatching.exactAlternatives`, `rankStockEntries`,
  `RankingConfig`, stock, alerts and privacy unchanged.
- Add tests for offline start, cached start, newer bundle, older bundle,
  corrupt cache, checksum mismatch and unsupported schema.

### 6.10 Acceptance tests

- Cold start with no network uses bundled v1 and shows the same Rx/equivalence
  behavior as today.
- Cached v2 is used without a network call.
- A newer server v3 is fetched and applied after the first frame.
- An older server v2 is ignored when the cache is v3.
- A checksum mismatch is rejected and the previous bundle is kept.
- An unsupported `schema_version` is rejected without a crash.
- A partial/invalid section rejects the whole bundle.
- The fetch never delays first paint and never shows a blocking error.
- The existing 373 tests and 82 goldens remain unchanged when the app change is
  made.

---

## 7. Dashboard anonymisation rules

### 7.1 Principles

- The dashboard is **aggregate-only**. There is no row-level view and no
  patient-level API for portal roles.
- Every metric has a stated definition, observation window and coverage
  definition. An unsuppressed metric shows its exact numerator, denominator and
  coverage percentage; a suppressed patient-derived metric withholds them.
- Small groups are suppressed. A filter or cross-tab must never reduce a group
  below the minimum.
- The dashboard does not show free-text notes, reporter ids, phone numbers,
  exact coordinates, tokens or timestamps finer than a day for patient-derived
  data.
- Operational data (stock updates, verification requests, catalogue metrics,
  curation releases) is not patient data and may be shown at pharmacy level to
  authorised staff. Patient-derived data is aggregate-only.

### 7.2 Minimum group size and suppression

**k = 10** for every patient/install-derived metric:

- disputes (active, resolved, by reason);
- alerts (created, seen, by medicine/pharmacy);
- any distinct install or reporter count;
- any geographic breakdown of patient data;
- any cross-tab of the above.

Rules:

1. Suppress any cell with a count from **1 to 9**. Show `—` and
   “suppressed (<10)”.
2. Zero may be shown only when the denominator is known and at least **k**, or
   the metric is not patient-derived. A zero with a denominator below k is
   suppressed because the denominator itself identifies a small group.
3. Apply k **after** all filters and group-bys. If a filter yields fewer than
   10 in a group, suppress the whole group. If any constituent cell is
   suppressed, suppress the total too when the total would let a viewer
   reconstruct it; do not expose the suppressed value through a total or a
   difference.
4. Do not allow drill-down, cross-filtering or sorting that can reconstruct a
   suppressed cell. If a combination yields <10, the API returns
   `suppressed: true` and no value.
5. Patient-derived time buckets are at least **one day**. No hourly buckets.
6. Geographic data is aggregated by governorate/area, never by exact latitude
   and longitude. Areas below k are rolled into “Other” or suppressed.
7. Per-pharmacy patient-derived metrics are **not shown**. The per-pharmacy
   table is operational only.
8. `dashboard.min_group_size` is stored in `portal_settings`, must be **>= 10**,
   and can only be increased. An owner change is audited.
9. A suppressed patient-derived cell returns `suppressed: true` with null
   `value`, `numerator`, `denominator` and `coverage_pct`. The UI may show the
   suppression threshold and the number of suppressed groups, but never the
   exact counts.

### 7.3 Coverage shown on every unsuppressed card

Every unsuppressed card and time-series point returns a coverage object:

```json
{
  "value": 12,
  "suppressed": false,
  "numerator": 12,
  "denominator": 15,
  "coverage_pct": 80.0,
  "eligible_definition": "decided verification requests with submitted_at and reviewed_at",
  "suppressed_groups": 1,
  "min_group_size": 10,
  "as_of": "2026-11-07T12:00:00Z",
  "lag_minutes": 4
}
```

For a suppressed patient-derived cell, `value`, `numerator`, `denominator` and
`coverage_pct` are null. The response still carries `suppressed: true`,
`suppressed_groups`, `min_group_size`, `as_of` and `lag_minutes`.

The UI must show:

- “Coverage 80.0% (12/15)” with a tooltip containing
  `eligible_definition` for an unsuppressed metric;
- “Coverage suppressed” instead of exact numbers for a suppressed
  patient-derived metric;
- the number of suppressed groups;
- the window and `as_of`;
- a **Low coverage** badge below 80%, and a **Partial data** badge below 50%;
- “No eligible data” when the denominator is 0, never `0%` or `0`;
- “Stale” when `lag_minutes > 60`;
- “Not measured” when a metric is missing, never zero.

### 7.4 Metric definitions

| Card | Metric | Formula | Denominator / coverage | k? |
| --- | --- | --- | --- | --- |
| Verification | Pending | `count(requests where status in ('pending','needs_info'))` | — | No (staff data) |
| Verification | Decided in window | `count(requests where status in ('approved','rejected') and reviewed_at in window)` | — | No |
| Verification | Median decision time | `percentile_cont(0.5) within group (order by reviewed_at - submitted_at)` in hours | Decided requests with both timestamps | No |
| Verification | Coverage | Decided with both timestamps / decided | `eligible_definition` above | No |
| Stock freshness | Active pairs | Distinct `(pharmacy_id, medicine_id)` with a latest `reported_at` in the last 90 days | — | No (pharmacist data) |
| Stock freshness | 0–24 h / 24–48 h / >48 h | Count active pairs by age of latest `reported_at` | Active pairs | No |
| Stock freshness | Coverage | Active pairs / pairs with any update in the last 365 days | Show both counts | No |
| Disputes | Active disputes | `count(disputes where resolved_at is null and reported_at > now() - 48h)` | — | **Yes** |
| Disputes | Dispute rate | Active disputes / active stock pairs × 100 | Active stock pairs | **Yes** |
| Disputes | Reason breakdown | Count by `reason` for active disputes | Active disputes | **Yes** per reason |
| Disputes | Pair coverage | Active disputes with a matching active stock pair / active disputes | Show numerator/denominator | **Yes** |
| Alerts | Created | `count(alert_events where fired_at in window)` | — | **Yes** |
| Alerts | Seen | `count(alert_events where seen = true)` | Created | **Yes** |
| Alerts | Seen rate | Seen / created × 100 | Created | **Yes** |
| Alerts | Push coverage | Events whose user has a current push token / created | Current token join; approximate, label it | **Yes** |
| Catalogue | Build metrics | Latest `catalogue_builds` + `catalogue_quality_metrics` | Measured metrics / expected metric keys | No |
| Curation | Current bundle | Latest `curation_releases.bundle_version` | — | No |
| Curation | Age | `now() - published_at` in days | — | No |
| Curation | Pending proposals | `count(proposals where status in ('submitted','approved'))` | — | No |
| Curation | Release coverage | Releases with a checksum / all releases | Show both counts | No |
| Portal activity | Actions | `count(portal_audit_log where occurred_at in window and outcome = 'success')` | — | No |
| Portal activity | Active users | `count(distinct actor_id)` in window | — | No |
| Portal activity | Coverage | Audit rows with actor_id / all rows (excluding purge rows) | Show both counts | No |

Notes:

- Disputes are patient-derived. Even the total active count is suppressed when
  it is 1–9, because it is a group of patients.
- Alerts are patient-derived. All counts are suppressed below 10.
- For every row marked **Yes**, `value`, `numerator`, `denominator` and
  `coverage_pct` are suppressed together when the relevant count is 1–9; the
  denominator is not returned if it would reveal a small group.
- Stock updates and verification requests are staff/pharmacist operational
  data, not patient data. They may be shown at pharmacy level.
- Catalogue and curation data are public data and need no k.
- Portal activity is internal staff data and needs no k.

### 7.5 Forbidden data and drill-downs

The dashboard and its API must never select or return:

- `pharmacy_disputes.reporter_id`, `note` or raw rows;
- `profiles.phone_e164` or any staff phone;
- `alert_subscriptions.user_id`, `alert_events.user_id`, `push_tokens.token`;
- saved medicines/pharmacies or barcode links;
- raw `pharmacy_stock_updates.created_by`;
- exact patient coordinates (the backend does not receive them);
- IP addresses or auth tokens;
- any free-text field that could contain personal data.

There is no “view rows behind this number” action. The only drill-down is from a
card to its time series, and the time series applies the same k rule.

### 7.6 Dashboard exports

- `dashboard_csv` contains only the aggregate cards and time series, with
  `value`, `numerator`, `denominator`, `coverage_pct`, `suppressed`,
  `suppressed_groups`, `min_group_size` and `window`.
- Suppressed cells are exported with `suppressed = true` and null `value`,
  `numerator`, `denominator` and `coverage_pct`, never `0`.
- The export includes the metric definitions and coverage notes so the numbers
  cannot be misread.
- No raw rows and no patient-level data, even for owners.

### 7.7 Worked examples

- **7 active disputes:** the total is suppressed (`—`, “suppressed (<10)”),
  the reason breakdown is suppressed, and `suppressed_groups` is at least 1.
  Coverage is also suppressed: showing 7/7 (100%) would reveal the suppressed
  count.
- **12 active disputes, three reasons with 4 each:** showing the total 12
  alongside three suppressed groups would let a viewer infer the small cells,
  so the total is suppressed too. The card shows `—` and `suppressed_groups = 4`
  (the total plus the three reasons).
- **A pharmacy with 2 open disputes:** the per-pharmacy table does not show
  dispute counts at all. The aggregate dashboard suppresses the total if it is
  below 10; if the total is at least 10 but the per-pharmacy cell is below 10,
  the per-pharmacy cell is not shown.
- **A filter for one pharmacy and one day:** if the patient-derived group is
  below 10, the API returns `suppressed: true` and no value, even if the
  unfiltered total is large.

### 7.8 Acceptance tests

- Counts 0, 1, 9, 10 and 11 produce the expected shown/suppressed result.
- A filter that reduces a group below k suppresses the whole group.
- A total is suppressed when a constituent cell is suppressed and the total
  could reconstruct it; a total is not used to reconstruct a suppressed cell.
- A suppressed patient-derived cell returns null numerator, denominator and
  coverage, not just a hidden value in the UI.
- A zero with a denominator below k is suppressed.
- Coverage formulas match the definitions; denominator 0 shows “No eligible
  data”.
- Low-coverage and stale badges appear at the right thresholds.
- No forbidden key appears in the JSON, CSV or UI.
- `dashboard.min_group_size` cannot be set below 10.
- Time series uses daily buckets for patient-derived metrics.
- Geographic output has no exact coordinates.

---

## 8. Security, privacy and audit

### 8.1 Access control

- Invite-only Supabase Auth; no public sign-up.
- TOTP MFA for every portal account; `aal2` is required by
  `portal_require_permission`.
- Role permissions are seeded in `portal_role_permissions` and checked on every
  function call. UI hiding is not a security control.
- Direct table writes are revoked; all writes go through audited
  security-definer functions.
- No service-role key in the browser. Auth-admin operations run in Edge
  Functions.
- Rate limits: 5 export jobs per user per 24 h, one running export per user,
  search/page caps (50–200 rows), and a single concurrent curation publish.
- The portal subdomain uses HSTS, a strict CSP, `frame-ancestors 'none'`,
  `X-Content-Type-Options: nosniff`, `Referrer-Policy: no-referrer`,
  `X-Robots-Tag: noindex`, and no third-party scripts.
- Recommended pilot controls: IP allowlist or VPN, separate staging and
  production projects, and alerting on failed permission checks and export
  volume.

### 8.2 PII map

| Data | Where it lives | Portal access | Protection |
| --- | --- | --- | --- |
| Pharmacist phone | `profiles.phone_e164` for `role = 'pharmacist'` | Approvals only, masked by default | Reveal permission + reason + audit |
| Patient phone | `profiles.phone_e164` for `role = 'patient'` | No portal access | Never selected |
| Portal staff phone | `profiles.phone_e164` if a portal user also has a mobile profile | No portal access | Never selected |
| Patient reports | `pharmacy_disputes` | Dashboard counts only | Never select `reporter_id`/`note`; k >= 10 |
| Patient alerts | `alert_events`, `alert_subscriptions` | Dashboard counts only | No `user_id`; k >= 10 |
| Push tokens | `push_tokens` | Dashboard count only | No token; k >= 10 |
| Saved lists / barcode links | Device + backend tables | No access | Not used by portal |
| Staff identity | `auth.users`, `portal_users` | Portal users/settings | Role-based; audit |
| Pharmacy business data | `pharmacies`, `pharmacy_hours` | Directory | Audited edits |
| Audit data | `portal_audit_log` | Admin/owner | Append-only; redacted |

Workflow lists (`portal_curation_history`, `portal_catalogue_issue_list`,
`portal_export_list`, `portal_audit_search`) return staff display names only;
they never return staff phone numbers or emails.

The portal adds **no new patient data collection**. It reads existing backend
data and aggregates it.

### 8.3 Audit immutability and retention

- `portal_audit_log` is append-only. `update` and `delete` are revoked from all
  client roles; `portal_audit_guard()` raises on any client attempt. The
  service-role retention purge is the only delete path and writes
  `audit.retention_purged` with the deleted count.
- Every write function inserts exactly one audit row in the same transaction.
  If the write rolls back, the audit row rolls back too. Background Edge
  Functions write `outcome = 'failure'` rows for failed jobs; SQL write
  functions roll back their audit row with the transaction, so a failed SQL
  write is not recorded as a success.
- `before`/`after` JSON is redacted by the writing function. It must not contain
  phone numbers, `reporter_id`, dispute notes, tokens, IP addresses or file
  contents.
- Audit rows store `actor_id`, `actor_name` and `actor_role` snapshots. If an
  auth user is deleted, `actor_id` becomes null but the name/role snapshot
  remains.
- Retention: **365 days**. The purge job deletes older rows after writing the
  `audit.retention_purged` summary row.
- Audit export requires `audit.read` + `export.audit`; it contains no secrets or
  patient PII.
- A hash chain (`prev_hash`/`entry_hash`) is a later hardening option. The MVP
  relies on append-only permissions, database backups and PITR.

### 8.4 Data retention

| Data | Retention | Notes |
| --- | --- | --- |
| Portal audit log | 365 days | Purge job writes a summary row |
| Export files | 7 days | Private bucket; purge job marks `expired` |
| Export job metadata | 365 days | Keep for audit; no file content |
| Verification requests | 24 months after decision | Proposed; confirm with legal |
| Curation releases | Indefinite | Public curation history; immutable |
| Catalogue builds/mirror | Indefinite | Public drug data; old builds may be archived |
| Dashboard aggregates | Not stored | Computed on the fly; materialized views optional and aggregate-only |
| Portal user accounts | Until deactivated + 90 days | Delete only when there is no curation or approval history; otherwise anonymize the display name and disable the auth user so four-eyes records remain |

### 8.5 Privacy policy and legal

This plan does not change the shipped pilot’s privacy behaviour. Before the
backend or portal is deployed:

- Update `docs/PRIVACY_POLICY_en.md` and `docs/PRIVACY_POLICY_ar.md` to describe
  the Supabase backend, the curation fetch and the staff access model.
- Confirm the Supabase region and any cross-border transfer with the privacy
  review.
- Confirm retention periods, especially verification requests and audit logs.
- Confirm that the portal’s staff access to pharmacist phone numbers is covered
  by the policy and internal access rules.
- Complete the controller/contact placeholders and host the policy at
  `Env.privacyPolicyUrl` before publishing.

### 8.6 Incident response

- Alert on repeated permission-denied errors, export spikes, publish failures
  and audit gaps.
- Keep database PITR and daily backups; test a restore before launch.
- A bad curation release is corrected by publishing a new higher version, not
  by editing history.
- A compromised portal account is deactivated and its sessions revoked; audit
  the action.
- A data incident follows the privacy policy’s notification process (to be
  written before launch).

---

## 9. Build order

### 9.1 Dependency graph

```text
Phase 0 decisions
      |
      v
Phase 1 DB foundation (roles, permissions, audit, verification requests)
      |
      v
Phase 2 Portal shell + audit log + portal users
      |
      +-------------------+
      v                   v
Phase 3 Approvals     Phase 3 Directory
      |                   |
      +---------+---------+
                v
Phase 4 Catalogue snapshot + quality page
                |
                v
Phase 4 Curation (Rx + equivalence) + publish + bundle
                |
                v
Phase 5 Dashboard + export
                |
                v
Phase 6 Mobile bundle fetch (separate app change)
                |
                v
Phase 7 Hardening + launch
```

### 9.2 Phases

#### Phase 0 — Decisions (no code)

- Confirm roles/permissions, MFA, Rx four-eyes, k = 10, coverage definitions,
  export retention, bundle schema and portal hosting.
- Confirm the privacy-policy update owner and the legal review.
- **Gate:** decisions recorded; no schema changes.

#### Phase 1 — Database foundation

- Migrations `0016`–`0017`: portal roles, permissions, settings, audit,
  verification requests.
- Seed the permission matrix.
- RLS/grants, helper functions, audit guard.
- Tests: permission matrix, audit append-only, last-owner protection,
  `portal_has_permission` false for inactive users.
- **Gate:** a test portal user can authenticate and read only permitted rows;
  direct writes fail.

#### Phase 2 — Portal shell and audit

- Web app skeleton: login, MFA enrolment, route guard, layout, Arabic/English,
  RTL, loading/empty/error/permission-denied states.
- Audit log page (read-only) to validate the audit plumbing.
- Portal users/settings screen.
- **Gate:** every role sees the correct navigation; audit search works; no
  service-role key in the client.

#### Phase 3 — Approvals and directory

- Approval queue, detail, decide, request-info, reveal-contact.
- Directory list, detail, create/edit, hours editor, verify/unverify.
- Tests: patient cannot be promoted; approval binds a pharmacy; hours
  validation; audit rows.
- **Gate:** a pharmacist can be approved end-to-end in staging; directory edits
  are audited.

#### Phase 4 — Catalogue quality and curation

- Catalogue snapshot ingestion + quality page + issue triage.
- Curation proposals/items/review/publish for Rx and equivalence.
- `curation_bundle` + checksum + baseline import.
- Tests: four-eyes, stale base, validation, publish, bundle JSON, checksum.
- **Gate:** staging publishes bundle version 2 and the bundle validates against
  the existing Dart parsers.

#### Phase 5 — Dashboard and export

- Dashboard functions/cards/time series/coverage/k suppression.
- Export jobs, worker, download, purge.
- Tests: k suppression, coverage math, no PII, CSV injection, signed URL
  expiry.
- **Gate:** an analyst can view the dashboard and export an aggregate CSV; an
  owner can export the audit log; no forbidden columns appear.

#### Phase 6 — Mobile bundle fetch (separate app change)

- Add `CurationBundleRepository`, cache, startup fetch, fallback.
- No ranking, matching, stock, alert or privacy changes.
- Tests: offline start, cached start, newer/older bundle, corrupt cache,
  checksum mismatch, unsupported schema, startup time.
- **Gate:** the app works offline with bundled data; online picks up bundle v2;
  the existing 373 tests and 82 goldens remain green.
- **Note:** this is app code and requires separate approval. This plan does not
  implement it.

#### Phase 7 — Hardening and launch

- Penetration test, RLS review, load test, backup/restore test, monitoring,
  retention jobs, incident runbook, staff training.
- Update the privacy policy and complete the placeholders.
- **Gate:** security and privacy sign-off; staging pilot with a small staff
  group; then production.

### 9.3 Why this order

- Audit and permissions come first because every write depends on them.
- Approvals and directory are simpler write workflows that prove the
  RLS/audit/function pattern before curation.
- The catalogue mirror comes before curation because validation needs the
  medicine index.
- Curation comes before dashboard/export because the dashboard shows curation
  status and the export includes the bundle.
- Dashboard and export come last because they aggregate data from all prior
  pages.
- The mobile fetch comes after a release has been published and validated in
  staging; it is a separate app change.
- Hardening is last but not optional: it is the launch gate.

---

## 10. Testing and acceptance

### 10.1 Permission and RLS tests

For every role and every function, test allowed and denied. At minimum:

- `owner` can do everything except review their own proposal.
- `admin` cannot manage owners and cannot write settings (`settings.write` is
  owner-only).
- `reviewer` can decide approvals and review curation, but cannot publish or
  export.
- `curator` can propose and triage, but cannot review or publish.
- `analyst` can read dashboard and request aggregate exports, but cannot read
  approvals, audit, Rx or equivalence.
- Inactive users are denied everywhere.
- Unauthenticated users can call only `curation_bundle`.
- Direct `select`/`insert`/`update`/`delete` on portal tables is denied; all
  access goes through the permission-checked functions.
- `portal_audit_write` is not executable by clients.

### 10.2 Workflow tests

- **Approvals:** patient cannot be promoted; pharmacist with `role_confirmed_at`
  can be approved; approval binds exactly one pharmacy; reject and needs-info;
  self-approval blocked; legacy queue row.
- **Directory:** create/edit validation; seven-day hours; overlap rejection;
  all-closed confirmation; verify permission and reason; no `is_mock` edit.
- **Catalogue:** metrics match the manifest; duplicate build rejected; issue
  create/triage/resolve; no catalog row write.
- **Curation:** draft-only edits; submit immutability; proposer cannot review;
  curator cannot review/publish; stale base rejected; warning note required;
  publish creates a new version; release immutable; baseline import.
- **Exports:** row cap; rate limit; forbidden columns; CSV injection; signed URL
  expiry; cancel; purge.
- **Audit:** every write creates one row; update/delete blocked; redaction;
  keyset pagination; export permission.
- **Portal users:** invite; role change; last owner protection; self-
  deactivation blocked; session revoke.

### 10.3 Curation bundle tests

- Schema version 1 validates; unknown keys ignored.
- OTC/prescription-only overlap rejected.
- Excluded brand also preferred rejected.
- Preferred brand not in the exact ingredient set is a blocking error.
- Preferred brand with unparsed form/strength is a warning.
- `bundle_version` strictly increases; old versions immutable.
- Checksum matches `payload_text`.
- `curation_bundle` returns only published releases.
- `up_to_date` works for equal/higher client versions.
- The existing `RxOverrides.parse` and `EquivalenceOverrides.parse` consume the
  sub-objects unchanged.

### 10.4 Dashboard tests

- k = 10 boundary: 0, 1, 9, 10, 11.
- Suppression after filters; no reconstruction through totals.
- Coverage formulas and `eligible_definition`.
- Denominator 0 -> “No eligible data”.
- Low coverage <80%, partial <50%, stale >60 min.
- No forbidden keys in JSON/CSV.
- Daily buckets for patient-derived metrics.
- Geographic rollup with no exact coordinates.
- `min_group_size` cannot be set below 10.

### 10.5 UI, accessibility and localisation

- Arabic and English, full RTL.
- Keyboard navigation, focus states, screen-reader labels, contrast.
- No colour-only status; icons/text accompany badges.
- 200% text scale without clipping.
- Loading, empty, error, permission-denied, offline and stale states on every
  page.
- Destructive actions require confirmation and show the audit id.

### 10.6 Performance and security

- Directory search < 300 ms p95.
- Audit search < 1 s p95 for 1 year of data.
- Dashboard summary < 2 s p95 at 100k stock/dispute rows.
- Bundle fetch < 500 ms p95; startup fetch never blocks first paint.
- CSP/HSTS/noindex verified; no service-role key in the bundle or source maps.
- Dependency scan and secret scan in CI.
- Penetration test before production.

### 10.7 Migration tests

- Fresh project: `0001`–`0023` in order.
- Upgrade from `0015` with existing data.
- Rollback plan: forward-only migrations; restore from backup for a failed
  production migration.
- RLS enabled on every new table; no table left with default grants.

---

## 11. Open decisions

These need a product, clinical or privacy decision before implementation. Each
has a recommendation, but none is silently assumed.

1. **MFA scope.** Require TOTP for every portal account (recommended) or only
   for owner/admin/reviewer. The plan assumes every account.
2. **Rx four-eyes.** Apply the same proposer/reviewer split to prescription
   status (recommended, because it is safety-sensitive) or allow a single
   reviewer to publish Rx changes. Equivalence already requires four-eyes.
3. **Portal users and mobile profiles.** Accept the default patient profile for
   staff accounts (recommended for MVP) or add a staff flag and exclude staff
   from mobile write policies in a separately approved change.
4. **Catalogue mirror ingestion.** CI job (recommended) or a manual service-role
   script. Either way, the portal never writes the mirror.
5. **Export retention.** 7 days for files and 365 days for audit metadata
   (recommended). Confirm legal/operational needs.
6. **Verification-request retention.** 24 months after decision (proposed).
   Confirm with legal.
7. **Bundle integrity.** SHA-256 checksum only (recommended for MVP) or an
   Ed25519 signature with a pinned key (stronger, more work).
8. **Dashboard k.** 10 (recommended). Confirm whether operational metrics also
   need a minimum group size; this plan does not apply k to staff/pharmacist
   operational data.
9. **Per-pharmacy operational visibility.** Show last stock update, active pairs
   and hours completeness (recommended). Do not show patient-derived counts per
   pharmacy.
10. **Portal hosting and SSO.** Separate subdomain + email/password + TOTP
    (recommended for the pilot) or SSO with an IdP that enforces MFA.
11. **IP allowlist/VPN.** Recommended for the pilot; confirm whether remote
    staff need access.
12. **Pharmacy self-service onboarding.** Out of scope. The directory page is
    staff-operated.
13. **Privacy-policy update owner.** Required before backend/portal launch; not
    part of this plan.
14. **Push/email notifications for approvals.** Out of scope for the MVP; the
    app sees verification on its next profile fetch.
15. **Hash-chain audit evidence.** Optional hardening; decide before a
    regulated audit requirement appears.
16. **Mobile verification-request submission.** The portal table and approval
    functions exist, but no mobile-side insert or Edge Function is defined in
    `0001`–`0017`. Without it, no real pharmacist can enter the approval queue;
    Phase A relies on legacy rows. This is a blocker for the pilot, not for
    Stage 2.
17. **Deferred stale-row tests.** Add stale-row tests for
    `portal_pharmacy_update` and `portal_catalogue_issue_update` when those
    functions land in Phase B. Phase A covers `portal_settings_set` and
    `portal_approval_decide`.
18. **Real TOTP/AAL end-to-end test.** The pgTAP AAL tests (27–30) simulate
    `request.jwt.claims` with `set_config`; they prove the database functions
    read and enforce the `aal` claim, not that GoTrue issues `aal2` only after
    a real TOTP verification. The real check was run manually against the local
    stack in Phase B Step 4: password sign-in produced `aal1`; `portal_me` was
    refused with HTTP 403, code `42501`, `mfa_required`; a TOTP factor was
    enrolled and verified with a generated code; the new JWT was `aal2` with
    `amr=password,totp`; a token refresh kept `aal2`; `portal_me` succeeded;
    and the factor was removed afterwards. This is not automated in CI yet.
    Add it to the release checklist or an integration suite before launch. Do
    not read "AAL tests pass" as "MFA works end to end".

    A manual browser check with a physical phone authenticator is still
    outstanding before Phase B Step 5. It must record the phone/device and
    authenticator app, the browser, that the 25-minute idle warning appears,
    and that sign-out happens at 30 minutes. The widget tests use a fake clock
    and do not prove the real browser timers.

    Partial Chrome timer run (disposable no-role account): aborted before the 25-minute warning. No warning or reset result recorded. 30-minute sign-out not claimed. Browser, server and test account cleaned up. Item 18 remains open.

    e0955ed fails widget_test.dart in isolation (title expectation fixed in 660488d). Branch HEAD is green. History not rewritten.

---

## Appendix A — New table DDL sketches

These are **design sketches, not applied migrations**. They show the intended
columns, checks and relationships. The migration files in §3.6 are the
implementation contract.

### A.1 Portal identity, settings and audit

```sql
create type public.portal_role as enum
  ('owner', 'admin', 'reviewer', 'curator', 'analyst');

create table public.portal_users (
  id           uuid primary key references auth.users(id) on delete cascade,
  role         public.portal_role not null,
  display_name text not null check (char_length(display_name) between 1 and 120),
  is_active    boolean not null default true,
  mfa_enrolled boolean not null default false,
  created_by   uuid references auth.users(id) on delete set null,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  last_seen_at timestamptz
);

create table public.portal_role_permissions (
  role       public.portal_role not null,
  permission text not null,
  primary key (role, permission)
);

create table public.portal_settings (
  key        text primary key,
  value      jsonb not null,
  updated_by uuid references auth.users(id) on delete set null,
  updated_at timestamptz not null default now()
);

create table public.portal_audit_log (
  id          bigint generated always as identity primary key,
  occurred_at timestamptz not null default now(),
  actor_id    uuid references auth.users(id) on delete set null,
  actor_name  text,
  actor_role  public.portal_role,
  action      text not null,
  entity_type text not null,
  entity_id   text,
  before      jsonb,
  after       jsonb,
  request_id  uuid,
  note        text,
  outcome     text not null default 'success'
                check (outcome in ('success', 'failure'))
);

create unique index portal_audit_request_once
  on public.portal_audit_log (request_id, action)
  where request_id is not null;
```

### A.2 Approvals

```sql
create type public.verification_request_status as enum
  ('pending', 'needs_info', 'approved', 'rejected', 'withdrawn');

create table public.pharmacist_verification_requests (
  id           uuid primary key default gen_random_uuid(),
  profile_id   uuid not null references public.profiles(id) on delete cascade,
  pharmacy_id  text not null references public.pharmacies(id) on delete cascade,
  status       public.verification_request_status not null default 'pending',
  source       text not null default 'request'
                 check (source in ('request', 'legacy')),
  evidence_url text,
  note         text check (note is null or char_length(note) <= 500),
  submitted_at timestamptz not null default now(),
  reviewed_by  uuid references auth.users(id) on delete set null,
  reviewed_at  timestamptz,
  review_note  text check (review_note is null or char_length(review_note) <= 500),
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

create unique index verification_requests_one_open_per_profile
  on public.pharmacist_verification_requests (profile_id)
  where status in ('pending', 'needs_info');
```

### A.3 Catalogue snapshot

```sql
create table public.catalogue_builds (
  id                   uuid primary key default gen_random_uuid(),
  catalog_data_version integer not null unique,
  schema_version       integer not null,
  built_at             timestamptz not null,
  source_dataset       text not null,
  source_license       text not null,
  row_count            integer not null check (row_count >= 0),
  db_size_bytes        bigint,
  manifest             jsonb not null,
  checksum             text not null,
  created_at           timestamptz not null default now()
);

create table public.catalogue_quality_metrics (
  build_id     uuid not null references public.catalogue_builds(id) on delete cascade,
  metric_key   text not null,
  metric_value numeric not null,
  denominator  numeric,
  share        numeric,
  measured     boolean not null default true,
  note         text,
  primary key (build_id, metric_key)
);

create table public.catalogue_medicines (
  build_id           uuid not null references public.catalogue_builds(id) on delete cascade,
  medicine_id        text not null,
  commercial_name_en text,
  commercial_name_ar text,
  scientific_name    text,
  brand              text,
  form               text,
  strength           text,
  pack_size          integer,
  route              text,
  price_egp          numeric,
  brand_norm         text,
  name_norm          text,
  scientific_norm    text,
  ingredient_key     text,
  search_text        text,
  primary key (build_id, medicine_id)
);

create table public.catalogue_issues (
  id                   uuid primary key default gen_random_uuid(),
  build_id             uuid not null references public.catalogue_builds(id) on delete cascade,
  medicine_id          text,
  issue_type           text not null check (issue_type in
                         ('missing_scientific_name', 'unparsed_strength',
                          'unparsed_form', 'duplicate', 'other')),
  severity             text not null default 'medium'
                         check (severity in ('low', 'medium', 'high')),
  status               text not null default 'open'
                         check (status in ('open', 'triaged', 'resolved', 'wont_fix')),
  assigned_to          uuid references auth.users(id) on delete set null,
  note                 text,
  resolved_in_build_id uuid references public.catalogue_builds(id) on delete set null,
  created_by           uuid references auth.users(id) on delete set null,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now()
);
```

### A.4 Curation

```sql
create table public.curation_releases (
  id             uuid primary key default gen_random_uuid(),
  bundle_version integer not null unique check (bundle_version > 0),
  schema_version integer not null default 1 check (schema_version > 0),
  payload        jsonb not null check (jsonb_typeof(payload) = 'object'),
  payload_text   text not null,
  checksum       text not null,
  published_by   uuid references auth.users(id) on delete set null,
  published_at   timestamptz not null default now(),
  notes          text
);

create table public.curation_proposals (
  id                   uuid primary key default gen_random_uuid(),
  kind                 text not null check (kind in ('rx_status', 'equivalence')),
  status               text not null default 'draft'
                         check (status in ('draft', 'submitted', 'approved',
                                           'rejected', 'published', 'withdrawn')),
  title                text not null check (char_length(title) between 3 and 160),
  rationale            text not null check (char_length(rationale) between 3 and 2000),
  base_release_id      uuid references public.curation_releases(id) on delete restrict,
  proposed_by          uuid not null references auth.users(id) on delete restrict,
  submitted_at         timestamptz,
  reviewed_by          uuid references auth.users(id) on delete set null,
  reviewed_at          timestamptz,
  review_note          text,
  published_release_id uuid references public.curation_releases(id) on delete restrict,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now(),
  constraint curation_reviewer_not_proposer
    check (reviewed_by is null or reviewed_by <> proposed_by),
  constraint curation_reviewed_fields
    check (status not in ('approved', 'published')
           or (reviewed_by is not null and reviewed_at is not null)),
  constraint curation_published_fields
    check (status <> 'published' or published_release_id is not null)
);

create table public.curation_proposal_items (
  id          uuid primary key default gen_random_uuid(),
  proposal_id uuid not null references public.curation_proposals(id) on delete cascade,
  item_type   text not null check (item_type in
                ('rx_set', 'equivalence_exclude', 'equivalence_prefer')),
  match_key   text not null check (char_length(match_key) between 1 and 200),
  value       jsonb not null,
  rationale   text,
  source_url  text,
  validation  jsonb not null default '{}'::jsonb,
  created_at  timestamptz not null default now(),
  unique (proposal_id, item_type, match_key)
);
```

### A.5 Exports

```sql
create table public.portal_export_jobs (
  id                 uuid primary key default gen_random_uuid(),
  kind               text not null check (kind in
                       ('directory_csv', 'catalogue_quality_csv',
                        'curation_bundle_json', 'dashboard_csv', 'audit_csv')),
  status             text not null default 'queued'
                       check (status in ('queued', 'running', 'ready',
                                         'failed', 'expired', 'cancelled')),
  requested_by       uuid references auth.users(id) on delete set null,
  requested_by_role  public.portal_role,
  requested_by_name  text,
  filters            jsonb not null default '{}'::jsonb,
  row_count          integer,
  storage_path       text,
  checksum           text,
  error_code         text,
  created_at         timestamptz not null default now(),
  started_at         timestamptz,
  completed_at       timestamptz,
  expires_at         timestamptz,
  downloaded_at      timestamptz,
  download_count     integer not null default 0
);
```

---

## Appendix B — Audit action catalogue

The audit page filters on these strings. Every write function must use one of
them (or add a new one in the same migration that adds the function).

| Action | Entity | When |
| --- | --- | --- |
| `approval.approved` | `profile` | Pharmacist approved and bound |
| `approval.rejected` | `profile` | Request rejected |
| `approval.info_requested` | `profile` | More evidence requested |
| `approval.contact_revealed` | `profile` | Full phone revealed, with reason |
| `pharmacy.created` | `pharmacy` | Directory create |
| `pharmacy.updated` | `pharmacy` | Directory edit |
| `pharmacy.verified` | `pharmacy` | `is_verified` changed, with reason |
| `pharmacy.hours_updated` | `pharmacy` | Seven-day hours saved |
| `catalogue_issue.created` | `catalogue_issue` | Issue opened |
| `catalogue_issue.updated` | `catalogue_issue` | Triage/severity/note changed |
| `catalogue_issue.assigned` | `catalogue_issue` | Assignee changed |
| `catalogue_issue.resolved` | `catalogue_issue` | Resolved or wont-fix |
| `rx.proposal_created` | `curation_proposal` | Rx draft created |
| `rx.item_upserted` | `curation_proposal_item` | Rx item added/changed |
| `rx.item_deleted` | `curation_proposal_item` | Rx item removed |
| `rx.proposal_submitted` | `curation_proposal` | Sent for review |
| `rx.proposal_withdrawn` | `curation_proposal` | Withdrawn before review |
| `rx.proposal_approved` | `curation_proposal` | Reviewer approved |
| `rx.proposal_rejected` | `curation_proposal` | Reviewer rejected |
| `rx.published` | `curation_release` | New bundle published |
| `equivalence.proposal_created` | `curation_proposal` | Equivalence draft created |
| `equivalence.item_upserted` | `curation_proposal_item` | Exclusion/preference added/changed |
| `equivalence.item_deleted` | `curation_proposal_item` | Exclusion/preference removed |
| `equivalence.proposal_submitted` | `curation_proposal` | Sent for review |
| `equivalence.proposal_withdrawn` | `curation_proposal` | Withdrawn before review |
| `equivalence.proposal_approved` | `curation_proposal` | Reviewer approved |
| `equivalence.proposal_rejected` | `curation_proposal` | Reviewer rejected |
| `equivalence.published` | `curation_release` | New bundle published |
| `export.requested` | `export_job` | Export queued |
| `export.ready` | `export_job` | File ready |
| `export.failed` | `export_job` | Worker failed; error code recorded |
| `export.downloaded` | `export_job` | Signed URL issued |
| `export.cancelled` | `export_job` | Cancelled by user/admin |
| `export.expired` | `export_job` | Purged after retention |
| `portal_user.invited` | `portal_user` | Invite sent |
| `portal_user.invite_resent` | `portal_user` | Invite email resent |
| `portal_user.role_changed` | `portal_user` | Role changed |
| `portal_user.deactivated` | `portal_user` | Account deactivated |
| `portal_user.reactivated` | `portal_user` | Account reactivated |
| `portal_user.sessions_revoked` | `portal_user` | Sessions revoked without deactivation |
| `settings.updated` | `portal_setting` | Owner changed a setting |
| `audit.retention_purged` | `portal_audit_log` | Retention purge, with count |
| `dashboard.exported` | `export_job` | Dashboard CSV requested |
| `curation.baseline_imported` | `curation_release` | Bundled JSON imported as version 2 |

---

## Appendix C — What the portal deliberately cannot do

- Edit `pharmacy_stock_updates` (no stock editing page).
- Resolve or edit `pharmacy_disputes` (disputes clear only through a confirmed
  pharmacist/POS update).
- Edit `alert_subscriptions`, `alert_events` or `push_tokens`.
- Read or edit saved lists, barcode links or recent searches.
- Change `RankingConfig` weights, tiers or `rankStockEntries`.
- Add sponsored/paid placement or a ranking column.
- Change `patient`/`pharmacist` mobile roles or `claim_role`.
- Promote a patient to pharmacist.
- Publish curation without a reviewer.
- Review its own curation proposal or approval request.
- Export patient-level rows or a suppressed dashboard cell.
- Bypass the dashboard minimum group size.
- Change the bundled catalog directly; only a new build can do that.
- Change the exact-equivalence rule in `MedicineMatching`.

---

## Appendix D — Definition of done for the plan

The portal design is ready to implement when:

1. The role/permission matrix in §2.3 is approved.
2. The four-eyes rules in §2.4 are approved for both Rx and equivalence.
3. The new tables and functions in §3 are accepted as an extension of
   `docs/BACKEND_PLAN.md`, with no changes to existing mobile policies.
4. Each of the eight pages has an owner, a backend dependency list and an
   acceptance test.
5. The bundle schema in §6.3 is approved and the first server version is
   planned as version 2.
6. The dashboard k = 10 rule and coverage definitions in §7 are approved.
7. The build order in §9 has a named owner and a staging environment.
8. The privacy-policy update is scheduled before backend/portal deployment.
9. The open decisions in §11 are resolved or explicitly deferred.
10. No app or web code has been written as part of this plan.

---

*End of plan.*

