# Feature 3 · Pharmacy details and "Report wrong stock"

Status: **implemented** against the mock pharmacies + the real drug catalog.
Stock reports are still session-only (a networked backend arrives in a later
phase). Reporting never substitutes a medicine, never sets/refreshes a stock
status and never changes ranking weights.

## User flow

```
Pharmacies tab → tap a pharmacy → Pharmacy details (/pharmacy/:id)
  → see "In stock here" → search a medicine at that pharmacy → current status shown →
  "Report wrong stock" → ReportSheet → choose a reason → submit →
  record marked "Needs check" (confirmed stock unchanged)

Medicine page → pharmacy card → "Report wrong stock" → ReportSheet
```

## Screens

### Pharmacies `/pharmacies`
- Each `PharmacyCard` is now tappable and opens the pharmacy detail page
  (`/pharmacy/:pharmacyId`).

### Pharmacy details `/pharmacy/:pharmacyId`
- **Header card**: name, address, distance + opening state (same tokens as the
  list), plus **Call** and **Directions** actions.
- **In stock here**: medicines currently confirmed in stock at this pharmacy
  (newest first, capped to `limit`), followed by a separate **Needs check** group
  of disputed records. Never renders a huge list.
- **Find a medicine here**: an `AppSearchField`; results (name + current
  `StockStatusBadge` + `FreshnessLabel`) limited to `kPharmacyMedicineSearchLimit`,
  each row with a **Report wrong stock** action that opens the `ReportSheet`.
- Empty prompt before a query, empty state when nothing matches, `ErrorView` with
  retry, `AppLoader` while loading, and the standing `MedicalNoticeBanner`.

### Report sheet (modal)
- Opened from a pharmacy's search results or from a pharmacy card on the medicine
  page. Title **Report wrong stock** and the context line
  "Tell us the real stock of {medicine} at {pharmacy}."
- Asks *why* the stock is wrong — `Not there` / `Wrong item` / `Closed` — each
  option icon + word + colour, never colour alone, ≥ 44 dp — plus an optional
  note (200 chars) and a privacy hint. Submit is enabled once a reason is chosen.
- Recorded as a `PharmacyDispute` (`StockDisputeReason` + `anonymousInstallIdProvider`
  reporter id, one report per device per day). It never becomes a status: the
  record is flagged **Needs check** and its reliability input drops to
  `RankingConfig.disputedReliability` (0.25), without promoting any tier.
- A confirmed pharmacist update clears the dispute. The sheet shows an in-sheet
  thank-you and refreshes every stock-derived provider (`stockVersionProvider`).

## Shared widgets added
`ReportSheet` (modal bottom sheet with reason options, optional note, privacy
hint, thank-you state, submit / cancel) in `core/widgets`, mirrored for RTL,
token colours only, exposed in the dev gallery.

## Rules respected
- Never auto-substitute medicine; the medical notice is shown on the detail page
  and the sheet only records a report.
- Unknown prescription status is never presented as OTC.
- Status is never colour alone; targets ≥ 44 dp; tokens + ARB for all copy.
- Rankings/weights and tier order untouched (`rankStockEntries`); a dispute only
  swaps the reliability input for `RankingConfig.disputedReliability` and marks
  "Needs check" (`RankingConfig.disputeExpiry` = 48 h).
