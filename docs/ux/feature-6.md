# Feature 6 — Pharmacy tools

Status: implemented (dev/mock). Phase 1 has no backend, so every sync/hours item
here is a clearly-labelled **mock** local implementation.

## Goal

Give a verified pharmacy account a fast, counter-ready way to keep its own
stock and opening hours correct, and to close the loop on the patient reports
("Needs check") raised in Feature 3 — without ever changing ranking weights,
tier order, or another pharmacy's data.

## A. Access rules

- Pharmacy screens are reachable only by a **verified pharmacy account**
  (`AuthSession.isPharmacist && pharmacyVerified`). The router pins an
  unverified pharmacy account to `/pharmacy/pending`; a patient is redirected
  away from every pharmacy tool route.
- A pharmacy account is bound to **one** pharmacy (`myPharmacyProvider`,
  deterministic from the account phone in Phase 1 — labelled mock). All writes
  go through `PharmacyTools` (`application/pharmacy_tools.dart`), which only
  ever uses that bound id, so a pharmacy can update only its own stock and hours.
- Every stock write is a `PharmacyStockUpdate` with
  `source = StockUpdateSource.pharmacist`, a client `reportedAt`, and the bound
  `pharmacyId`. A write clears any "Needs check" dispute for the pair (already
  in the repository, kept).

## B. Stock quick update (`/updates`, the "Stock" tab)

- Search the real catalog in **English and Arabic** (the existing normalised
  search), plus a recent-items list (`pharmacy_recent_items_v1`, per device).
- The selected item shows a card: name, strength, form, pack size.
- `TwoTapStockToggle` in **instant** mode (`instantConfirm: true`): a single tap
  writes the new status immediately (optimistic) and shows a snackbar
  **"Updated to {status}."** with an **Undo** action for 4 s. Undo restores the
  previous status *and* timestamp.
- **Confirm still correct** refreshes the timestamp without changing status.
- "Last confirmed …" via `FreshnessLabel`. When an active patient dispute
  exists the row shows **Needs check** and its reason.
- "Updated recently": the pharmacist's recent items with their badges. An item
  older than 24 h shows **Unconfirmed** plus a one-tap **Confirm still correct**.
- Offline (mock): updates are queued (`pharmacy_pending_updates_v1`) and shown
  with a **waiting to sync** badge; they sync when the mock connection returns.
  Conflict rule = last write wins by client timestamp; a queued update older
  than the stored record is **dropped** with a clear message.
- Anti-accident: tapping the current status is a no-op; rapid taps are debounced
  by a `_busy` guard; a failed write shows a 200 ms shake (respecting
  `AppMotion.resolve`) and an error message.

## C. Reports on my items (`/pharmacy/reports`)

- Newest-first list of the pharmacy's active patient disputes: medicine, reason
  (Not there / Wrong item / Closed), time, and the note. **Notes are shown only
  here**, never to other patients, and the reporter is never shown.
- Per report: **Confirm stock** (writes a status, clears the dispute) and
  **Fix stock** (choose the correct status). Empty state when there are none.

## D. Opening hours editor (`/pharmacy/hours`)

- Seven weekday rows (Mon→Sun), each with an open switch, up to **two** periods
  per day, and Open/Close time pickers. A **night duty** toggle with a short
  explanation. A **Closed** state per day.
- Validation: close ≠ open; periods on a day must not overlap; at least one open
  day, or an explicit "permanently closed" confirmation.
- Save at the bottom; leaving with unsaved changes warns first.
- Hours are stored as `OpeningHours` (`pharmacy_hours_v1`) and overlaid onto the
  pharmacy everywhere the catalog is read, so the patient side's **Open until …**
  and the **Open now** filter use them (device local time — no hard-coded
  timezone or DST rule). Overnight periods (e.g. 09:00→02:00) are supported: a
  period whose close is `<=` open wraps past midnight.

## E. Verification pending

`/pharmacy/pending` unchanged. In dev, "Simulate approval" verifies the account
and lands on the **Stock** tab (`/updates`).

## F. States and design

Loading skeletons / empty / error+retry / offline / stale for every data view.
Tokens only (no hard-coded colour, size or string; ARB for ar + en). Status is
icon + word. Touch targets ≥ 44 dp (the toggle options are larger for a busy
counter). Text ≥ 12 sp, 200 % text scale safe. `EdgeInsetsDirectional`,
`Semantics` labels, reduced motion respected.

## Data & files

- `lib/shared/models/opening_hours.dart` — `OpeningHours`, `DayHours`,
  `TimePeriod`, validation, `isOpenAt`.
- `lib/shared/data/pharmacy_hours_store.dart` — SharedPreferences-backed store
  (`pharmacy_hours_v1`) shared by both catalog repositories, and the overlay.
- `CatalogRepository` gains `disputesFor`, `pharmacyHours`, `hoursFor`,
  `setPharmacyHours`.
- `lib/features/pharmacy_portal/` — `data/sync_repository.dart` (mock queue),
  `application/portal_providers.dart`, `application/pharmacy_tools.dart`
  (`PharmacyTools`, the single stock writer),
  `presentation/{updates_page,pharmacy_reports_page,pharmacy_hours_page}.dart`.
- `lib/core/widgets/two_tap_stock_toggle.dart` — `instantConfirm`.
- `lib/core/widgets/sync_pending_badge.dart` — the "waiting to sync" badge.

## Rules kept

- Ranking weights and tier order unchanged (`RankingConfig` untouched); only the
  pharmacy objects fed to ranking carry new hours.
- Never auto-substitute; unknown Rx stays unknown; no hard-coded tokens; patient
  report "Needs check" logic unchanged.
