# Feature 2 · Search, availability and the medicine page

Status: **implemented** against the bundled SQLite catalog (25,066 rows), with the
10-medicine mock catalog for tests. The restock alert is a local bookmark now
(Feature 4 turns it into a real alert surface).

## Screens

### Home `/`
- Brand header: `wafra_mark` + "Wafra" + tagline.
- Search entry (read-only field) that opens the Search tab.
- "Recent searches" chips (cleared via header action) and "Common medications" chips
  (up to 8 entries resolved from `assets/mock/top_medicines.json` against the
  bundled catalog, so the home rail never loads the full 25k-row catalog). Short
  safety note pinned at the bottom.

### Search `/search`
- Prominent search field + barcode button that opens the scanner (`/scan`,
  Feature 5).
- **Live suggestions** while typing (250 ms debounce): medicine name with the matched
  part highlighted in brand colour + active-ingredient line + "500 mg · Tablet · 20"
  summary + availability check when a fresh report exists.
- **Bidi-safe names**: suggestions, recent chips and common chips render the English
  drug name LTR (`DrugName`) while the surrounding UI keeps the app direction.
- **English search normalisation**: case and punctuation (`.`, `-`, `/`, `+`, `&`)
  are ignored, `gm` folds to `g`, and numbers join their units — `"augmentin 1g"`,
  `"augmentin 1 gm"` and `"AUGMENTIN 1 GM 14 F.C. TABS."` all match, and
  `"F.C." == "FC"`. Arabic normalisation is unchanged and mixed
  `"بانادول 500"` works. Match order: exact brand → brand prefix → brand / name /
  display contains → ingredient → Arabic alias → token-only. Capped at 30 results.
- Filter chips: **In stock** / **Open now** (applied to the suggestion list).
- No results → hint + **"Search by active ingredient"** (`SearchQuery.ingredientOnly`,
  matches ingredient names only, Arabic-normalised).
- Recent searches are stored in `recent_searches_v2`; legacy v1 Arabic entries are
  resolved to English display names on first load, so old entries still open the
  correct product.

### Medicine page `/medicine/:id`
- Facts card: name, category, prescription-only / "Ask your pharmacist" chip, and the
  **reference price** ("Reference price only. Prices may have changed.") when known.
- **Status card**:
  - *In stock*: green pill + "In stock at N pharmacies" + quiet "Alert me when back".
  - *Out of stock*: red card "Not available nearby." (+ "N equivalents are in stock.")
    + "Ask your pharmacist" chip when Rx status is unknown + **"Set restock alert"** CTA.
  - Alert toggle persists locally (`restockAlertsProvider`) and confirms via SnackBar.
- **Nearest with stock**: filter chips (In stock / Open now / Nearest), a List/Map toggle
  (Map disabled with "The interactive map opens in Google Maps."), then `SearchPharmacyCard`
  for every available pharmacy: name + distance · hours line + `StockStatusBadge` +
  `FreshnessLabel` + Call + Directions.
- **Unconfirmed reports**: stale (≥ 24 h) available pharmacies shown below, visually
  quieter (`muted` cards) but never hidden.
- **Equivalents (exact only)**: `MedicineMatching.exactAlternatives` is the
  single source of truth. A candidate must have an **identical active-ingredient
  set**, an **overlapping dosage form** and an **overlapping normalised
  strength**. For combination products the parsed strength-component count must
  equal the ingredient count. Products with an unparsed strength or form are
  never comparable: they never appear as alternatives and never receive
  alternatives (the page shows the "equivalents can't be shown" hint). Capped at
  4 in-stock candidates, always under the `MedicalNoticeBanner`. The separate
  **"Same ingredient, different strength or form. Ask your pharmacist."** list
  (`relatedAlternatives`) is never counted in "N equivalents are in stock".
- **Data quality**: products with no scientific name show **no ingredient line**
  (nothing is invented); products with an unparsed strength/form show the cleaned
  English raw name including dose and pack text.
- **Data and sources** row → `/about`.

### About `/about`
- What you see (ranking explanation), drug-data + reference-price disclaimer, the standing
  medical notice and the "mock data" label.

## Shared widgets added
`FreshnessLabel` ("Confirmed 12 min ago" / "Unconfirmed" after 24 h, icon + word),
`AlternativeCard`, `AppFilterChip` + `FilterChipsRow`, `SearchPharmacyCard`
(name/distance/hours/badge/freshness/Call/Directions, `muted` variant), and
`MedicineTile`, which renders the **strength · form · pack** summary line
(`500 mg · Tablet · 24`) so two packs of the same brand stay distinguishable.
All in `core/widgets`, mirrored for RTL, token colours only.

## Rules respected
- Every alternative sits under the persistent medical notice; nothing is auto-substituted.
- Unknown Prescription status is never labelled OTC.
- Status is never colour alone; stale reports are labelled, not hidden.
- Rankings/weights untouched (`rankStockEntries`).