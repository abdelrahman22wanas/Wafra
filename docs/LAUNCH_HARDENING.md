# Phase 7 — hardening and launch readiness

This is the evidence checklist for Wafra’s Phase 7 hardening and launch gate.
The portal plan is maintained on the portal branch; this file tracks evidence
across the mobile app and backend. It records what must be verified in actual
staging/production projects; a checked-in test alone does not count as
deployment evidence.

## Current status

| Workstream | Status | Evidence needed to close |
| --- | --- | --- |
| Security and RLS review | Not signed off | Independent review of grants, policies, `SECURITY DEFINER` functions, Edge Functions, role matrix, and service-role boundaries; attach findings and remediation PRs. |
| Penetration test | Not started | Approved staging URL and test accounts; test unauthenticated access, role escalation, IDOR, rate limits, upload/download links, and session revocation. No production data. |
| Load test | Not started | Run against staging with representative catalogue, dashboard, curation, and export traffic; record workload, p95/p99 latency, errors, and resource use. |
| Backup and restore | Not verified | Capture a database backup and private Storage inventory, restore to an isolated project, then compare schema, row counts, retention state, and application reads. Record RPO/RTO. |
| Monitoring and alerting | Not configured | Alert on elevated RPC/Edge Function 5xx, auth failures, export backlog/failures, retention-job failures, and database/storage capacity. Assign an on-call owner. |
| Retention jobs | Not deployment-verified | Confirm the export purge function and scheduler are deployed, authenticated with server-side secrets, run on schedule, and leave an audit record. |
| Incident runbook | Drafted below | Add named contacts, escalation channel, and approved communication templates before pilot. |
| Staff training | Not started | Train owners, admins, reviewers, curators, analysts, and support staff on MFA, four-eyes review, PII handling, exports, and incident escalation; record attendance. |
| Privacy and release gates | Blocked on owner inputs | Publish the reviewed privacy policy at the canonical HTTPS URL; provision and verify the release signing key. Issues #6 and #7 track these gates. |

## Security and RLS review checklist

- [ ] Test every portal role against each read/write function and table; include
  inactive users and anonymous callers.
- [ ] Confirm direct client table writes are denied and service-role access is
  limited to the documented workers.
- [ ] Review `SECURITY DEFINER` search paths, grants/revokes, idempotency,
  audit writes, stale-row checks, export authorization, and signed URL expiry.
- [ ] Verify no phone numbers, patient identifiers, exact coordinates, or
  unsuppressed patient-derived counts appear in dashboard/export responses.
- [ ] Review auth/session revocation, MFA enforcement, rate limits, and Edge
  Function input validation.
- [ ] Record reviewer, date, commit/migration version, findings, and linked
  remediation PRs.

Use an isolated staging project and synthetic data. Never copy production PII
into a test fixture or penetration-test environment.

## Backup and restore exercise

1. Record the project, migration head, backup timestamp, and expected RPO/RTO.
2. Create an encrypted database backup using the approved Supabase backup
   process; record its checksum and storage location.
3. Inventory the private `portal-exports` bucket and retention state. Do not
   make the bucket public to simplify recovery.
4. Restore into a separate isolated project and apply no migrations until the
   restored migration head and schema have been recorded.
5. Verify table counts, RLS/grants, audit append-only behavior, curation
   releases/checksums, and representative RPC results.
6. Record elapsed restore time, data-loss window, failures, and corrective
   actions. Delete the isolated copy under the approved retention process.

## Monitoring and retention operations

- Keep project URL, anon key, service-role key, signing secrets, and export
  worker secrets in their respective managed secret stores. Never put service
  credentials in app Dart defines or CI logs.
- Alert on sustained increases in API/Edge Function 5xx, auth denial spikes,
  failed export jobs, queued jobs past their service target, missing purge
  executions, and database/storage capacity thresholds.
- The retention scheduler must call only the server-side purge endpoint with
  its secret. Verify one successful run, one failure alert, and one audit trail
  in staging before enabling production scheduling.
- Set an owner and backup owner for alert acknowledgement and escalation.

## Incident response first steps

1. Triage severity and affected systems; preserve timestamps and request/job
   identifiers without copying unnecessary personal data.
2. If credentials may be exposed, revoke/rotate the affected key or session
   through the provider console and verify old credentials fail.
3. Pause affected exports or scheduled workers if they could widen exposure;
   preserve audit records and relevant logs.
4. Notify the incident owner and privacy contact using the approved internal
   channel. Do not speculate about scope or notify users before the owner’s
   privacy/legal review.
5. Restore service only after the cause is contained. Record timeline, impact,
   evidence, user communication decision, remediation, and follow-up owner.

## Pilot exit gate

Phase 7 is complete only when the security/privacy owners sign off, the backup
restore and load exercises have evidence, monitoring and retention alerts have
been observed in staging, staff training is recorded, and open release blockers
are resolved. The current status is **in progress; not approved for production**.
