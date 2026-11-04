# Data quality — bundled drug catalog

The app ships a pre-built SQLite database (`assets/db/drugs_v1.db`) generated
offline from the [Egyptian drug database](https://github.com/karem505/egyptian-drug-database)
(CC0-1.0). Nothing is fetched at runtime; the asset is copied to the app support
directory on first launch and opened with the `sqlite3` native build.

## Source

| | |
| --- | --- |
| Dataset | Egyptian drug database |
| Source | https://github.com/karem505/egyptian-drug-database |
| License | CC0-1.0 |
| Dataset updated (per source) | June 2026 |
| Build date | 2026-11-03 |
| Schema version | 2 |
| `kCatalogDataVersion` | 3 |
| Columns | `commercial_name_en`, `commercial_name_ar`, `scientific_name`, `manufacturer`, `drug_class`, `route`, `price_egp` |

The dataset has **no barcode** and **no OTC/prescription flag**.

## Rebuild

```
dart run tool/build_drug_db.dart ^
  --csv tool/data/raw/egyptian-drugs.csv ^
  --out assets/db/drugs_v1.db ^
  --manifest assets/db/drugs_manifest.json ^
  --report tool/data/raw/db_build_stats.json
```

Bump `kCatalogDataVersion` in `lib/shared/data/db/catalog_database.dart` and the
`schemaVersion` in the manifest whenever the asset is regenerated. It is
currently **3** (bumped after the dose/casing rebuild); the schema itself is
still 2. The builder sets SQLite `user_version = 2` and writes
`assets/db/drugs_manifest.json`.

## Row counts (build 2026-11-03)

Every share below uses the **25,066 kept rows** as the denominator; only the
source-row line is measured against the 25,070 input rows. Counts are read from
`assets/db/drugs_manifest.json` and `tool/data/raw/db_build_stats.json` for the
2026-11-03 rebuild.

| Metric | Count | Share |
| --- | ---: | ---: |
| Source rows | 25,070 | 100% |
| Duplicate rows dropped | 4 | — |
| **Kept rows** | **25,066** | |
| Rows without a scientific name | 2,308 | 9.2% |
| Rows with a price | 25,066 | 100.0% |
| Rows with a null price | 0 | 0.0% |
| Rows with an unparsed strength | 14,548 | 58.0% |
| Rows with an unparsed form (after route fallback) | 2,622 | 10.5% |
| Rows whose form came from the route column | 3,355 | 13.4% |

Database size: **30,945,280 bytes (~29.5 MB)** (schema v2 adds normalised and
display columns).

The count differs between the repository description and its README, so the
number is measured, not assumed: **25,070** source rows, **25,066** kept.

## What is parsed

* **Strength** — parsed from `commercial_name_en` when present (`500 MG`,
  `1 GM` → `1000 mg`, `1.2G` → `1200 mg`, `2MG/ML`, `100MCG`). A European
  thousands separator is read as thousands only for count units, so
  `50.000 I.U.` → `50000 iu` and `10.000 MCG` → `10000 mcg`, while real
  decimals stay decimal (`1.102G` → `1102 mg`, `3.125MG`). Left null when the
  name carries no dose (e.g. `PANADOL EXTRA 48 F.C. TABS.`,
  `CONGESTAL 20 TABS.`); rows with a dose that does not parse keep it as text
  in the display name rather than inventing a strength.
* **Dosage form** — parsed from the name; when the name has none, the `route`
  column supplies it (3,355 rows). Forms still unknown after both: 2,622
  (~10.5%), mostly food, cosmetics and device-like names (`NAN MILK`,
  `SIMILAC MILK`, `DEXTROSE SODIUM CHLORIDE`, `ARANESP PREF. SYRINGE`).
* **Pack size** — the trailing integer in the name (`... 20 F.C.TABS.` → 20).
* **Ingredients** — from `scientific_name`, split on `+`, with parenthetical
  synonyms stripped (`PARACETAMOL(ACETAMINOPHEN)` → `PARACETAMOL`). 2,308 rows
  carry no scientific name and therefore no ingredients; they can never match as
  equivalents, and the UI shows **no ingredient line** for them (nothing is
  invented).
* **Display name** — `Medicine.name` is the English display name in both UI
  languages. Parsed products show the English commercial brand
  (`commercial_name_en`); products whose strength/form could not be parsed show
  the cleaned raw English name, including dose and pack text
  (`MedicineParser.cleanDisplayName`): title-cased, keeping `F.C.`, `GM`, `MG`,
  `ML`, `MCG`, `MIU`, `IU`, `UI`, `KG` uppercase and decimal concentrations
  such as `0.5ML`. Hyphen segments are title-cased (`Abivit-A`, `Acnetin-A`,
  `5-Fluorouracil-Ebewe`); `5-HT` keeps its short segment uppercase. The Arabic
  commercial name (`commercial_name_ar`) is retained only as a phonetic/search
  alias and is never displayed.

## Search

* Normalisation (`lib/core/utils/search_normalizer.dart`) folds tashkeel,
  tatweel, the alef forms, alef maqsura/yeh, ta marbuta/heh and Arabic-Indic
  digits. For English it ignores case and punctuation (`.`, `-`, `/`, `+`, `&`),
  folds `gm` to `g`, and joins numbers to units, so `augmentin 1g`,
  `augmentin 1 gm` and `AUGMENTIN 1 GM 14 F.C. TABS.` match; `F.C.` equals `FC`.
  Mixed `بانادول 500` works.
* Schema v2 adds `name_norm`, `name_ar_norm`, `display_name`, `display_norm`
  and spaced `search_text`; `search_index` is the unspaced concatenation. The
  primary path uses **FTS5** over `search_text` when the bundled SQLite exposes
  it (verified for the `sqlite3` package build); indexed `LIKE` on
  `brand_norm` / `name_norm` / `display_norm` / `scientific_norm` /
  `name_ar_norm` / `search_index` is merged in when FTS returns fewer than the
  cap.
* Rank order: exact brand → brand prefix → brand / name / display contains →
  ingredient → Arabic alias → token-only. Results are capped at 30; the UI
  debounces at 250 ms and each query returns in under 100 ms against the shipped
  DB.

## Curation

The dataset has no OTC flag, so every medicine defaults to `RxStatus.unknown`
and is **never** shown as OTC. Two hand-maintained, pharmacist-review files
amend the data at runtime:

* `assets/mock/rx_overrides.json` — brands reviewed as OTC or prescription-only.
  Prefix-matched, longest entry wins; anything unlisted stays unknown.
* `assets/mock/equivalence_overrides.json` — `excluded` brands/ingredients that
  must never appear as alternatives, and `preferred` brands to order first for a
  given active-ingredient set.

## Known limitations

* No barcode, no OTC/prescription flag, no official Arabic name in the source.
* 58% of products have no parseable strength and 10.5% have no parseable
  form after the route fallback. Because the equivalents rule requires a
  known strength *and* a known form (shared by the same product and the
  candidate), those products are never offered as alternatives and never
  receive equivalents (see `MedicineMatching.exactAlternatives` in
  `lib/shared/domain/medicine_matching.dart`). They instead show their cleaned
  English raw name. The display count is measured at build time (14,548
  unparsed-strength rows out of 25,066 kept).
* Rows without a scientific name have no ingredient line and can never be
  equivalents.
* Prices are reference-only and may be stale.
* Pharmacies and stock reports remain clearly-labelled mocks in Phase 1.
