# Feature 2 · Search, availability and the medicine page

Status: **implemented** against the bundled SQLite catalog (25,066 rows), with the
10-medicine mock catalog for tests. The restock alert is a local bookmark now
(Feature 4 turns it into a real alert surface).

## Screens

### Home `/`
- Brand header: `wafra_mark` + "Wafra" + tagline.
- Search entry (read-only field) that opens the Search tab.
- "Recent searches" chips (cleared via header action) and "Common medications" chips
  (first 8 of the catalog). Short safety note pinned at the bottom.

### Search `/search`
- Prominent search field + barcode button (scanner is Feature 5; shows "coming soon").
- **Live suggestions** while typing (250 ms debounce): medicine name with the matched
  part highlighted in brand colour + active-ingredient line + "500 mg · tablet · 20"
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
- **Equivalents**: every alternative must share an active ingredient with the
  selected medicine; both the medicine and the alternative must have a
  **parsed strength and dosage form**. The code uses
  `MedicineMatching.isEquivalentCandidate` (ingredient overlap, comparable
  state) as the single source of truth; products with an unparsed strength or
  form yield no equivalents and are never offered as alternatives. This is
  surfaced to the user (hint + a small "equivalents can't be shown" message
  when unparsed) and capped at 4 in-stock candidates. Always under the
  `MedicalNoticeBanner`. Related products ("Same ingredient, different strength
  or form. Ask your pharmacist.") are a **separate list** and are never counted
  in "N equivalents are in stock".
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
(name/distance/hours/badge/freshness/Call/Directions, `muted` variant).
All in `core/widgets`, mirrored for RTL, token colours only.

## Rules respected
- Every alternative sits under the persistent medical notice; nothing is auto-substituted.
- Unknown Prescription status is never labelled OTC.
- Status is never colour alone; stale reports are labelled, not hidden.
- Rankings/weights untouched (`rankStockEntries`).