# Web portal — implementation status

Status of the database layer described in [`WEB_PORTAL_PLAN.md`](WEB_PORTAL_PLAN.md).
Everything listed here is covered by `supabase db reset` + `supabase test db`.

## Migrations

| File | Plan section | Contents |
| --- | --- | --- |
| `0016_portal_roles_audit.sql` | §3.2.1, §3.3.1–3.3.2 | roles/permissions enums, `portal_users`, `portal_settings`, `portal_audit_log`, permission helpers, audit guard, user/settings functions |
| `0017_verification_requests.sql` | §3.2.3, §3.3.3 | `pharmacist_verification_requests`; approvals queue/detail/decide/request-info, masked phone + reveal-with-reason |
| `0018_portal_has_permission_grant.sql` | §3.3.1 | execute grant for `portal_has_permission` |
| `0020_catalogue_curation_schema.sql` | §3.2.4 | `catalogue_issues`, `curation_releases`, `curation_proposals`, `curation_proposal_items` + enums; RLS deny-by-default |
| `0021_portal_write_functions.sql` | §3.3.4–3.3.6 | directory create/update/verify/hours; catalogue issue create/update; curation proposal/item/submit/withdraw/review/publish; payload transforms |
| `0022_portal_export_jobs.sql` | §3.2.5 | `portal_export_jobs` queue/history table; deny-by-default + worker grants |
| `0023_portal_export_functions.sql` | §3.3.8–3.3.9 | `portal_export_request/list/cancel/authorize`, `portal_audit_export`, retention-day lookup |
| `0024_curation_bundle.sql` | §6.2–6.4 | `curation_bundle` (anon-granted mobile read), publish-time payload validator, publish redefinition |
| `0025_export_storage_retention.sql` | §3.2.5, §3.4 | private `portal-exports` bucket (no Storage policy), `portal_export_purge_expired` |
| `0026_export_authorize_expiry.sql` | §3.3.8 | authorise refuses an overdue ready job before the purge runs |
| `0027_curation_validator_fixes.sql` | §3.3.6 | fixes the `rx_set` validation message; marks payload helpers STABLE |
| `0028_catalogue_schema.sql` | §3.2.3 | `catalogue_builds`, `catalogue_quality_metrics`, `catalogue_medicines`; RLS deny-by-default, service-role DML only |
| `0029_portal_read_repoint.sql` | §3.3.5–3.3.6 | repoints `portal_catalogue_builds`, `portal_catalogue_quality`, `portal_catalogue_issue_list`, `portal_curation_history` at the 0020/0028 tables |
| `20261201234404_curation_read_contracts.sql` | §3.3.6 | Replaces synthetic stock-shaped curation reads with current-release and proposal-diff JSONB contracts |
| `20261202000307_dashboard_plan_contract.sql` | §3.3.7, §7 | Adds date-scoped dashboard JSON, daily series, source coverage and operational pharmacy rows; suppresses small patient-derived dispute/alert counts |
| `20261202001541_export_worker_lifecycle.sql` | §3.3.8–3.3.9 | Adds service-role dashboard export access and audited worker completion/failure/expiry transitions |
| `20261202012000_phase5_dashboard_metrics_suppression.sql` | §3.3.7, §7 | Adds verification timing, stock freshness bands, dispute/alert coverage, catalogue quality details, curation age/checksum coverage, and complementary suppression |

## Function surface

- **Reads** (§3.3.4–3.3.7): portal reads now back approvals, directory,
  catalogue, curation, dashboard and daily dashboard series. Curation reads
  return published bundle/proposal JSON; dashboard contracts follow the plan.
- **Writes** (§3.3.4–3.3.6): 14 functions, `SECURITY DEFINER`,
  `search_path = public, pg_temp`, permission-checked, audited in-transaction,
  idempotent on `p_request_id`.
- **Exports** (§3.3.8–3.3.9): request/list/cancel/authorize + audit export;
  5 jobs/user/24 h, one queued-or-running job per user, `audit_csv` needs
  `audit.read` + `export.audit`. Worker lifecycle is audited; deployment and
  scheduler setup are documented in `supabase/functions/README.md`.
- **Mobile bundle** (§6.2): `curation_bundle(p_client_version)` is the only
  anon-granted function. It returns published data only; checksum is
  `sha256(payload_text)`.

## Tests

| File | Tests | Focus |
| --- | --- | --- |
| `phase_a.sql` | 32 | permission matrix, audit append-only, last-owner, settings, approvals |
| `phase_b_read_functions.sql` | 49 | read-function denial paths, happy paths, JWT-claim role switching |
| `phase_c_write_functions.sql` | 8 | write-function denial paths, happy paths, four-eyes, publish versioning |
| `phase_d_export_functions.sql` | 9 | export denial paths, kind validation, rate limit, one-running, cancel/authorize |
| `phase_e_curation_bundle.sql` | 10 | anon bundle read, up-to-date/behind, checksum, payload + item validation |
| `phase_f_export_retention.sql` | 9 | bucket privacy, purge semantics, audit, overdue download refusal |
| `phase_g_catalogue_schema.sql` | 8 | mirror tables, RLS/no policies, cascade, uniqueness, portal roles denied, service_role writes |
| `phase_h_curation_read_contract.sql` | 8 | curation JSONB read shapes, proposal payload projection, permission boundaries |
| `phase_i_dashboard_plan_contract.sql` | 34 | dashboard result shapes, all 1–9 and 10 dispute/alert thresholds, date filtering, complementary suppression and no-PII checks |
| `phase_j_export_worker_lifecycle.sql` | 7 | service-role-only dashboard export and worker lifecycle grants |

The portal-facing files set JWT claims with `set_config('request.jwt.claims', ...)`
and switch to the `authenticated` role, so the security-definer grants are
exercised as a real client would. The catalogue-mirror file instead asserts the
privilege boundary directly (`authenticated`/`anon` denied, `service_role` can
write).

The files are re-runnable: `supabase test db` does not roll back, so each
write-heavy file clears the state it owns at the start. The audit log is
append-only and is never cleared.

## Remaining work

- **Edge Functions** (§3.4): export worker/download/purge are implemented but
  need secrets and a scheduler in the target Supabase project. `portal-invite-user`,
  `portal-user-admin`, and the optional `curation-bundle` ETag wrapper remain.
- **Portal UI**: approvals, directory, catalogue, curation, dashboard and
  export pages are implemented in the current feature branch. Audit, staff and
  settings pages remain placeholders.
- **Phase 5 dashboard completeness**: issue #39 is implemented on the open
  dashboard completion PR; the gate stays pending review and merge. Issue #42
  now has a schema-versioned catalogue metric contract on the portal hardening
  branch: schema 2 expects nine documented keys; missing, null, and unmeasured
  values count as uncovered, and unknown keys are excluded. The migration adds
  database regression coverage, but it has not run locally because Docker is
  unavailable in this environment. Review and database CI remain required.
- **Read-function rework**: `0029` repointed four reads
  (`portal_catalogue_builds`, `portal_catalogue_quality`,
  `portal_catalogue_issue_list`, `portal_curation_history`). Still deferred:
  - `portal_catalogue_search` — plan key `scientific_name` has no source column
    in `catalogue_medicines`, and `pack_size` is documented as int but the
    mirror stores text.
- **Mobile bundle fetch** (plan phase 6): implemented on
  `mobile/phase-6-curation-bundle` and merged by PR #43 into
  `portal/phase-5-dashboard-complete`. It
  keeps bundled overrides available offline, validates cached and fetched
  bundles as a unit, and applies newer releases in the background. Configure
  `SUPABASE_URL` and `SUPABASE_ANON_KEY` with Dart defines to enable fetching;
  without them the app stays offline. Focused repository tests were added, but
  could not be run in this environment because Flutter is not installed.
- **Hardening** (plan phase 7): release safeguards (#45) and the launch
  evidence checklist/incident runbook (#46) are merged to `main`. Pen/load
  tests, monitoring, backup/restore evidence, retention schedule, staff
  training, signing credentials, and a published privacy URL remain open
  release gates.

## Phase checklist

| Phase | Status | Notes |
| --- | --- | --- |
| 1–4 | Implemented on feature branches; awaiting PR review/merge | Backend, approvals, directory, catalogue and curation work is present in the open phase PR stack. |
| 5 | Implemented on feature branches; awaiting PR review/merge | Dashboard and export are in draft PRs #40–#41; canonical catalogue metric coverage is in PR #48. |
| 6 | Merged to portal branch; validation pending | PR #43 merged into `portal/phase-5-dashboard-complete`. Flutter validation and a configured staging v2 fetch remain to verify. |
| 7 | Started; release gates remain open | Release safeguards (#45) and checklist/runbook (#46) are merged to `main`. Security review, pen/load tests, backup/restore evidence, monitoring, retention, staff training, signing credentials, and published privacy URL remain. |

The current stopping point is Phase 7 implementation in review: issue #42 has
PR #48, but database CI has not run. GitHub Actions jobs are blocked before
startup by an account billing lock; local database execution is unavailable
because Docker cannot connect. Continue by restoring CI execution, validating
PR #48, and then completing Phase 7 evidence and owner-provided release inputs.
