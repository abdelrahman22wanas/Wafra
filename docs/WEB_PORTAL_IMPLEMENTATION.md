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

## Function surface

- **Reads** (§3.3.4–3.3.7): the 14 Phase B reads (`0019`) are merged on `web`.
  Four catalogue/curation reads were repointed at the workflow tables by
  `0029`; `portal_catalogue_search`, `portal_curation_current_release` and
  `portal_curation_diff` still approximate stock data (see below).
- **Writes** (§3.3.4–3.3.6): 14 functions, `SECURITY DEFINER`,
  `search_path = public, pg_temp`, permission-checked, audited in-transaction,
  idempotent on `p_request_id`.
- **Exports** (§3.3.8–3.3.9): request/list/cancel/authorize + audit export;
  5 jobs/user/24 h, one queued-or-running job per user, `audit_csv` needs
  `audit.read` + `export.audit`.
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

The portal-facing files set JWT claims with `set_config('request.jwt.claims', ...)`
and switch to the `authenticated` role, so the security-definer grants are
exercised as a real client would. The catalogue-mirror file instead asserts the
privilege boundary directly (`authenticated`/`anon` denied, `service_role` can
write).

The files are re-runnable: `supabase test db` does not roll back, so each
write-heavy file clears the state it owns at the start. The audit log is
append-only and is never cleared.

## Not implemented (out of scope for the migrations branch)

- **Edge Functions** (§3.4): `portal-invite-user`, `portal-user-admin`,
  `portal-export-worker`, `portal-export-download`, `portal-export-purge`,
  `curation-bundle` (ETag wrapper).
- **Portal UI** (plan phases 2–5): the `web/` shell has navigation and auth;
  feature pages are still placeholders.
- **Read-function rework**: `0029` repointed four reads
  (`portal_catalogue_builds`, `portal_catalogue_quality`,
  `portal_catalogue_issue_list`, `portal_curation_history`). Still deferred:
  - `portal_catalogue_search` — plan key `scientific_name` has no source column
    in `catalogue_medicines`, and `pack_size` is documented as int but the
    mirror stores text.
  - `portal_curation_current_release` / `portal_curation_diff` — documented as
    `returns jsonb`, not the current table shapes.
- **Mobile bundle fetch** (plan phase 6): app-side change, explicitly out of
  scope for this plan.
- **Hardening** (plan phase 7): pen test, load test, monitoring, runbook.
