# Wafra Backend and Database Plan (V2)

Status: DRAFT. Companion to docs/BACKEND_PLAN.md and docs/WEB_PORTAL_PLAN.md.
Scope: the Supabase backend and Postgres database for the mobile app and the admin portal.
Out of scope: payments, delivery, prescriptions, paid reservations, hosted deployment (separate workstream).

---

## 1. Pilot area

| Item | Value | Status |
|---|---|---|
| Pilot area | Alamein (exact place to confirm: New Alamein, Alamein city, or named district) | TO CONFIRM |
| Governorate | Matrouh | TO VERIFY |
| Mock city centre (lat, lon) | Taken from OpenStreetMap, with source URL and date | TO VERIFY |
| Pilot pharmacy target | 15 (BR1 in the proposal), to be revisited for the new area | TO DECIDE |
| Previous area | Kafr Az-Zayyat, Gharbia (reference only) | REPLACED |

Rules:
- Coordinates come from a real source (OpenStreetMap), recorded with date and URL. No estimated coordinates.
- The pharmacy target is revisited against the new area's population and pharmacy density before BR1 is restated.
- Mock seed data stays labelled is_mock = true.
- Changes to lib/ and assets/ happen on a separate branch, never on web.

---

## 2. Architecture

| Layer | Responsibility | Location |
|---|---|---|
| Database | Source of truth: tables, RLS, SQL functions, audit | supabase/ (Postgres) |
| Server logic | SQL functions and RLS first; Edge Functions only where a secret must be held | supabase/functions/ |
| Mobile client | Patient and pharmacist app | lib/ (Flutter, main; later app-backend) |
| Web client | Administrator portal | web/ (Flutter Web, web) |

Principles:
- No separate API server in the pilot. Clients call database functions with the publishable key and the user's session.
- The database enforces security. Client checks are usability guards only.
- Service-role key and SMS or push keys exist only in Edge Function secrets. Never in web/, lib/, assets/ or git.
- Every write function locks its row, checks optimistic concurrency, and writes its audit row in the same transaction.

---

## 3. Database: existing

| Migration | Contents |
|---|---|
| 0001–0015 | Mobile baseline, verbatim from docs/BACKEND_PLAN.md: pharmacies, profiles, pharmacy_hours, pharmacy_stock_updates (append-only for clients), pharmacy_disputes, alert_subscriptions, push_tokens, pharmacy_barcode_links, stock functions, RLS, grants, realtime, dev seed |
| 0016 | Portal roles, permissions, portal_users, portal_role_permissions, portal_settings, portal_audit_log, portal_me, settings and user functions |
| 0017 | pharmacist_verification_requests, approval functions (queue, detail, decide, request info) |
| 0018 | portal_has_permission grant fix: SQL-only, no execute for public, anon, authenticated or service_role |

Tests: supabase test db, 32 pgTAP tests on the local stack.

---

## 4. Database: to build

### 4.1 Read functions (14, to verify against the migrations)

| Page | Function | Notes |
|---|---|---|
| Directory | portal_directory_list | Masked contact by default |
| Directory | portal_directory_detail | Masked contact unless approvals.reveal_contact |
| Directory | portal_pharmacy_hours_get | Shows edit source and time, not the editor's identity |
| Catalogue | portal_catalogue_builds | Returns source_dataset and source_license |
| Catalogue | portal_catalogue_quality | Quality metrics only |
| Catalogue | portal_catalogue_search | Paged, trigram-indexed |
| Catalogue | portal_catalogue_issue_list | Paged |
| Rx and equivalence | portal_curation_current_release | Read only |
| Rx and equivalence | portal_curation_diff | Read only |
| Rx and equivalence | portal_curation_history | Read only |
| Dashboard | portal_dashboard_summary | Aggregates only |
| Dashboard | portal_dashboard_timeseries | Aggregates only; small groups hidden |
| Dashboard | portal_dashboard_coverage | Coverage shown next to every chart |
| Dashboard | portal_dashboard_pharmacy_table | Minimum group size enforced |

Excluded from this list:
- portal_validate_curation_item (a 15th function; add when the Rx page needs validation badges)
- portal_export_list, portal_audit_export (create export jobs)
- curation_bundle (mobile delivery, not a portal page)

Each read function:
- calls portal_require_permission (aal2 and an active role required);
- returns no contact data unless the caller holds approvals.reveal_contact;
- has pgTAP tests for anon, patient, aal1, inactive user and the happy path.

### 4.2 Write functions (existing, to harden)

- portal_approval_decide: optimistic concurrency via p_expected_updated_at; rejects rebinding an already-verified pharmacist; idempotent by request_id.
- portal_settings_set: key whitelist and floors (min_group_size at least 10; export retention at least 7 days; audit retention at least 365 days).
- portal_user_set_role and portal_user_set_active: last active owner protected; owner-role changes need manage_owners.
- portal_pharmacy_update and portal_catalogue_issue_update: stale-row tests deferred (open item 17); must be added before these are exposed.

### 4.3 Catalogue curation and publish (later)

Specified only after the review workflow is written: proposer and reviewer separation, validation, publish, rollback. Not built in the first phase of this plan.

### 4.4 Export and storage (later)

portal_export_jobs, a private storage bucket with policies, export functions. Built after the read paths are tested.

---

## 5. Edge Functions

| Function | Purpose | Secret used | Audit |
|---|---|---|---|
| portal-invite-user | Invite an admin through the admin API | service role | Yes |
| portal-user-admin | Resend invite; revoke sessions | service role | Yes |
| sms-otp (later) | Send OTP for patients and pharmacists | SMS provider key | Yes |
| push-send (later) | Send alert notifications | push provider key | Yes |

Rules for every Edge Function:
- Verify the caller's session and permission before any privileged call.
- Never return a secret or a raw provider error to the client.
- Log every action to portal_audit_log, including failures.
- Unit tests with a faked admin client, plus one local integration run.

---

## 6. Security and privacy rules

- RLS enabled on every table; no policy means deny. Tested.
- Stock history is append-only for clients (no update or delete policy).
- Phone numbers are masked in portal output by default.
- Dashboard data is aggregated; groups below the minimum size are hidden.
- Ranking constants and equivalence rules are not editable from any client.
- Every write is idempotent by request_id.
- Admin sessions: aal2 required; 30-minute idle and 8-hour absolute limits enforced in the client; the database enforces aal2.
- Internal helpers have no execute grant for client roles.

---

## 7. Testing

| Level | Tool | Required coverage |
|---|---|---|
| Database | pgTAP | Denial for anon, patient, wrong pharmacy, inactive, aal1, stale token; happy path for every function |
| Migrations | supabase db reset | Clean rebuild from migration 0001 |
| Edge Functions | Unit tests with a faked admin client; one local integration run | Auth check, permission check, audit row written |
| Clients | flutter analyze, flutter test | Protected-path rules per branch |

A migration change is not accepted until db reset and test db both pass on a clean stack.

---

## 8. Phases

| Phase | Content | Exit criteria |
|---|---|---|
| A (done) | Migrations 0001–0018; approval and settings writes; auth tests | 32/32 pgTAP |
| B | 14 portal read functions with tests | Each function passes denial and happy-path tests |
| C | Harden writes (open item 17); last-owner and rebinding tests | Stale-row tests for all write functions |
| D | Edge Functions: invite, user admin | Unit and local integration pass; audit rows verified |
| E | Catalogue curation workflow, then publish | Proposer and reviewer separation proven by tests |
| F | Exports and storage | Private bucket policies tested |
| G | Mobile connection on app-backend | After the package ID is chosen |
| H | Alamein pilot data | Real coordinates; labelled mock until verified |

---

## 9. Branch per work item

| Work item | Branch | Based on | Touches | Merge target |
|---|---|---|---|---|
| Backend plan V2 (this document) | docs/backend-plan-v2 | main | docs/ | main |
| Portal read functions (Phase B) | web/read-functions | web | supabase/ | web |
| Write-path hardening (Phase C) | web/write-hardening | web | supabase/ | web |
| Edge Functions: invite and user admin (Phase D) | web/edge-functions | web | supabase/functions/, web/ | web |
| Portal read-only pages (Step 5) | web/read-only-pages | web | web/ | web |
| Catalogue curation workflow (Phase E) | web/curation | web | supabase/, web/ | web |
| Exports and storage (Phase F) | web/exports | web | supabase/, web/ | web |
| Hosted deployment | release/hosted-portal | web | docs/, deployment config | web, then main |
| Mobile connection (Phase G) | app-backend | main | lib/, assets/, pubspec.yaml | main |
| Alamein pilot data (Phase H) | app-backend/alamein-data | app-backend | lib/, assets/ or supabase/seed.sql | app-backend |

Rules for every branch:
- One work item per branch. Do not combine phases.
- One pull request per branch, with the phase and exit criteria from section 8 in the description.
- Branches that touch lib/, assets/ or pubspec.yaml never merge into web.
- A branch merges only when its tests pass on a clean stack: supabase db reset and supabase test db for database work; flutter analyze and flutter test for client work.
- Delete the branch after its PR merges.
- Names are lowercase and hyphen-separated, with the area first.

---

## 10. Open decisions

1. Exact Alamein location and the pilot pharmacy target.
2. Hosted Supabase project: region, owner bootstrap, data-residency review.
3. SMS provider for Egyptian numbers (not chosen).
4. Push provider for alerts (Firebase Cloud Messaging is the usual choice; not decided).
5. Privacy and legal review before any real personal data is stored.
6. Mobile package ID (permanent once published).
7. Whether the mobile app connects on app-backend, and when.

---

## 11. Risks

| Risk | Mitigation |
|---|---|
| Wrong coordinates for the pilot area | Source from OpenStreetMap; record source; verify on the map |
| Read functions leak contact data | Masked by default; tests for the reveal permission |
| Dashboard reveals small groups | Minimum group size enforced in SQL; coverage shown |
| Stale writes overwrite newer data | p_expected_updated_at on every write; stale-row tests |
| Edge Function leaks a secret | Secrets only in function env; error responses sanitised |
| Scope creep into payments | Payments plan is separate and gated on legal review |

---

## 12. Acceptance for this plan

- Pilot area recorded with verified coordinates and governorate.
- Each Phase B function has denial and happy-path pgTAP tests.
- supabase db reset and supabase test db pass on a clean stack.
- Protected paths unchanged on branch web.
- No secrets in git.