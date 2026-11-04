# Feature 4 · Alerts and Saved

Status: **implemented** against the mock pharmacies + the real drug catalog.
Alerts and saved lists are stored locally on the device (SharedPreferences);
a networked backend arrives in a later phase.

## Honest limitation (shown in the UI)

Alerts only fire for stock changes made **on this device** (the in-app
pharmacist/POS mock). There is no push backend yet, so the Alerts tab shows a
standing note: *"In this pilot, alerts only work for stock changes recorded on
this device."* (`alertsMockLimitation`).

## User flow

```
Medicine page → bell (follow) → FollowSheet (radius 1 / 3 / 5 km) → Follow
  → Alerts tab (/alerts) → follow list (edit / delete + Undo) → recent feed
  → allow notifications (PermissionExplainer: Allow / Not now)

Saved:
  Medicine tile / medicine page → heart → saved
  Pharmacy card / pharmacy page → heart → saved
  Alerts app bar bookmark  or  Profile → "Saved"  → /saved (Medicines | Pharmacies)
```

## Alerts

### Follow sheet (modal)
- Opened from the bell on the medicine page (and re-opened to edit an existing
  follow). Title, context line "{medicine}", then **radius** `ChoiceChip`s at
  1 / 3 / 5 km (default `kDefaultAlertRadiusKm` = 3), a short body note and the
  `alertsMockLimitation` note.
- Primary action **Follow** / **Update**; delete is available from the Alerts
  list, not the sheet. The bell wiggles once (400 ms) on follow, respecting
  `AppMotion.resolve` (reduced motion → no animation).

### Alerts tab `/alerts`
- App bar has a **Saved** bookmark (`/saved`).
- `PermissionExplainer` card while notifications are not granted and not
  dismissed: *"We only notify you about medicines you follow."* with **Allow
  notifications** and **Not now**. Allow asks the OS; if the OS refuses, the
  card switches to a denied variant (*"Notifications are off. You will still see
  new alerts here in this tab."* + **Enable notifications**) and alerts still
  land in the in-tab feed. Not now hides the card without asking.
- **Medicines you follow** section (`alertsFollowingTitle`): one row per followed
  medicine (name, radius, **Edit** (`alertsEdit`) → reopens the sheet, delete →
  snackbar with **Undo**).
- **Recent alerts** section (`alertsRecentTitle`): the alert feed, newest first,
  each row "{medicine} is now available at {pharmacy}." with a relative
  timestamp, plus **Clear**. Empty states for both sections
  (`alertsEmptyTitle` = "No medicines followed yet"). Medicine names in the
  follow list and alert rows are wrapped with `isolateLtr()` so Latin names stay
  LTR inside the RTL layout.
- Dev-only (**`kDebugMode`**) **Check now** button re-runs the monitor.

### Firing rules (strict)
An alert fires for a followed medicine only when **all** hold:
- the record is **confirmed** by a pharmacist/POS (never a patient report),
- the status is **in stock** or **low** (never out of stock / needs-check),
- it is **fresh** — reported within `kStockFreshnessThreshold` (24 h),
- there is **no active dispute** on the (pharmacy, medicine) pair,
- the pharmacy is within the followed **radius** of the user location.

Then, one alert per (medicine, pharmacy) is emitted and de-duplicated:
`alertSuppressionFor` suppresses a pair if an alert already fired within
`kAlertRepeatWindow` (24 h) **or** the previous alert for the pair was already
**seen** — so an alert never repeats after it has been read. Firing reuses the
existing ranking leaf (`classifyCandidate`) and never duplicates or changes
ranking weights / tier order.

### Notification
- `flutter_local_notifications` (^22.3.1), Android with `POST_NOTIFICATIONS`
  (API 33+) and core-library desugaring. Only an immediate `show()` is used —
  no scheduling. Channel `wafra_stock_alerts_v1`, bilingual constant channel
  name (system UI only).
- Title `alertsNotificationTitle`; body is the same "{medicine} is now available
  at {pharmacy}." localized at fire time via
  `AppLocalizations.delegate.load(ref.read(localeProvider))` (the monitor has no
  `BuildContext`). The medicine name is wrapped with `isolateLtr()` before it is
  put into the notification text. No medical advice, no exclamation mark.

## Saved

### Saved page `/saved`
- Two segments: **Medicines** and **Pharmacies**, each name-sorted, each with
  its own empty state and hint.
- Hearts appear on `MedicineTile`, the medicine details page, `PharmacyCard` and
  the pharmacy details page. `SaveHeartButton` uses `IconButton(isSelected: …)`
  so the toggled state is exposed to assistive tech (`savedAdd` / `savedRemove`).

## Persistence

| Data | Key |
|------|-----|
| Alert subscriptions | `restock_alerts_v2` |
| Alert event feed (cap 50, newest first) | `restock_alert_events_v1` |
| Saved medicines | `saved_medicines_v1` |
| Saved pharmacies | `saved_pharmacies_v1` |

## Shared widgets added
`SaveHeartButton`, `AlertBellButton`, `PermissionExplainer` in `core/widgets`;
`PharmacyCard` moved from `pharmacies_page.dart` into `core/widgets` (now with
an optional saved heart) and `MedicineTile` gained the same. All exposed in the
dev gallery.

## Rules respected
- Never auto-substitute medicine; alerts carry no medical advice.
- Unknown prescription status is never presented as OTC.
- Status/state is never colour alone; targets ≥ 44 dp; tokens + ARB only.
- Ranking weights and tier order untouched; alerts reuse the ranking leaf.
