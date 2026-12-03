# Docs reconciliation — Stage 2 references, row counts, archive FIXUP_PROMPT

**Source commit:** `05ffc93` — *"Docs: reconcile Stage 2 references, row counts, and archive FIXUP_PROMPT"*
**Parent:** `f030102`
**Diff:** 9 files changed, **145 insertions**, **46 deletions** (including one rename)
**Type:** documentation-only reconciliation; no code, ranking, safety or privacy change

> **History note.** This repository's history is squashed into two commits. `05ffc93` is
> already an ancestor of `main`, so a branch created from it has nothing to merge. The
> branch for this PR therefore adds this document only; the diff described below is the
> original commit's diff.

---

## 1. What this commit does

This commit brings the documentation in line with the code and the rebuilt catalog after
the Stage 2 (Phase B) work:

- updates row-count denominators to the 25,066 kept rows,
- records `kCatalogDataVersion` = 3 (while the SQLite schema remains v2),
- documents the real exact-alternatives rule (`MedicineMatching.exactAlternatives`),
- corrects the equivalents limitation reference,
- updates test/golden counts (373 tests, 82 goldens) and release APK sizes,
- reconciles pharmacy-portal file names with the code (`PharmacyTools`,
  `pharmacy_hours_page.dart`),
- records the `isolateLtr()` handling for alert medicine names,
- moves `FIXUP_PROMPT.md` into `docs/archive/` with a historical note,
- adds the docs-reconciliation entry to `CHANGES.md`.

### Added / changed / removed at a glance

| Kind | Count | Files |
| --- | ---: | --- |
| **Added** | 2 | `docs/archive/FIXUP_PROMPT.md` (moved/renamed with new note), new sections in `CHANGES.md` and `docs/STATE.md` |
| **Changed** | 7 | `CHANGES.md`, `README.md`, `docs/DATA_QUALITY.md`, `docs/PROGRESS_REPORT.md`, `docs/STATE.md`, `docs/ux/feature-2.md`, `docs/ux/feature-4.md`, `docs/ux/feature-6.md` |
| **Removed** | 1 | `docs/FIXUP_PROMPT.md` (old path) |

### Per-file diff

| File | Added | Removed | Kind |
| --- | ---: | ---: | --- |
| `CHANGES.md` | 37 | 0 | New docs-reconciliation section |
| `README.md` | 3 | 2 | Link to archived fixup prompt |
| `docs/DATA_QUALITY.md` | 12 | 4 | Counts, version, limitation |
| `docs/PROGRESS_REPORT.md` | 35 | 16 | Test/golden/release refresh |
| `docs/STATE.md` | 25 | 1 | Date + reconciliation section |
| `docs/FIXUP_PROMPT.md` → `docs/archive/FIXUP_PROMPT.md` | 2 | 0 | Rename + historical note |
| `docs/ux/feature-2.md` | 19 | 15 | Equivalents/search/home updates |
| `docs/ux/feature-4.md` | 5 | 2 | Bidi alert names |
| `docs/ux/feature-6.md` | 7 | 6 | Portal file names + search |
| **Total** | **145** | **46** | 9 files |

---

## 2. Detailed changes per file

### 2.1 `CHANGES.md` (+37 / −0)

Adds a new top section, **"Docs reconciliation (2026-11-04)"**, before the Stage 2
follow-up history. It records:

- `CHANGES.md` already carried the full Stage 2 history; nothing was recreated.
- `docs/ux/feature-2.md` now documents `MedicineMatching.exactAlternatives`: identical
  active-ingredient set + overlapping form + overlapping normalised strength; combination
  products require strength components equal to the ingredient count; unparsed products
  never appear and never receive alternatives; the separate related list is never counted.
  The barcode button is documented as opening `/scan` (Feature 5), the home rail as
  resolving `assets/mock/top_medicines.json`, and `MedicineTile` as showing the
  **strength · form · pack** line.
- `docs/DATA_QUALITY.md` now uses **25,066 kept rows** as the denominator everywhere
  except the source-row line, corrects "Rows with a price" from 25,070 to 25,066, records
  `kCatalogDataVersion` = 3, and points the limitation at `exactAlternatives`.
- `docs/PROGRESS_REPORT.md` refreshed to **373 tests**, **82 goldens**,
  `kCatalogDataVersion` 3, the dose-parsing fix (thousands IU/MCG, decimal G/MG,
  unparseable doses kept as text), and the release APK sizes.
- `docs/ux/feature-6.md` file names reconciled with the code —
  `application/pharmacy_tools.dart` (`PharmacyTools`, the single writer) and
  `presentation/pharmacy_hours_page.dart`; no `PortalActions` or
  `hours_editor_page.dart`.
- `FIXUP_PROMPT.md` moved to `docs/archive/FIXUP_PROMPT.md` with the historical note;
  `README.md` and the progress report link to the archive path.
- Final pass: row counts re-checked against `assets/db/drugs_manifest.json` and
  `tool/data/raw/db_build_stats.json` (unchanged: 2,308 / 14,548 / 2,622 / 3,355 against
  25,066 kept); portal search documented as English **and** Arabic; alert names documented
  as `isolateLtr()`-wrapped; `"panadol"` and `"augmentin 1g"` added to the manual flow.
- Explicit statement: **no code, ranking, safety or privacy behaviour changed**.

### 2.2 `README.md` (+3 / −2)

Replaced the remaining-work pointer:

```diff
-See `docs/FIXUP_PROMPT.md` for the remaining work and `CHANGES.md` for what
-changed in this revision.
+See `docs/archive/FIXUP_PROMPT.md` (historical; all steps are done except the
+applicationId, launcher icon and Cairo fonts) and `CHANGES.md` for what changed
+in this revision.
```

### 2.3 `docs/DATA_QUALITY.md` (+12 / −4)

- Adds `kCatalogDataVersion` = **3** to the source table (schema version stays 2).
- Clarifies the rebuild note: version 3 was bumped after the dose/casing rebuild; the
  SQLite `user_version` remains 2.
- Adds a denominator note: every share uses the **25,066 kept rows**, except the
  source-row line measured against 25,070 input rows; counts come from
  `assets/db/drugs_manifest.json` and `tool/data/raw/db_build_stats.json`.
- Corrects **"Rows with a price"** from 25,070 to **25,066** (100.0% of kept rows), with
  null price still 0.
- Updates the equivalents limitation reference from
  `MedicineMatching.isEquivalentCandidate` to `MedicineMatching.exactAlternatives`.

### 2.4 `docs/PROGRESS_REPORT.md` (+35 / −16)

- Date: 2026-11-02 → **2026-11-04**.
- Situation line: 361 → **373 tests**; Stage 2 description adds **dose-safe parsing**.
- Feature 2 wording: `"500 mg · tablet · 20"` → `"500 mg · Tablet · 20"`; barcode
  placeholder → **barcode button opening the scanner (Feature 5)**.
- Feature 7: 76 component goldens → **76 + 6 bidi = 82 total**.
- Schema section: `kCatalogDataVersion` 2 → **3** (bumped after the dose/casing rebuild);
  adds a **Dose-safe parsing** paragraph:
  - European thousands only for IU/UI/MCG counts: `50.000 I.U.` → `50000 iu`,
    `10.000 MCG` → `10000 mcg`;
  - real decimals stay decimal: `1.102G` → `1102 mg`, `3.125MG`;
  - unit conversions: `1.2G` → `1200 mg`, `1 GM` → `1000 mg`;
  - display units `MIU`, `KG`, hyphenated brands;
  - 43 thousands-count tokens audited, 0 wrong; unparseable doses stay text, never a
    guessed number.
- Tests heading 361 → **373 passing**; adds Stage 2 follow-up coverage:
  thousands-separator IU/MCG, decimal G/MG preservation, `1.2G` conversion,
  leading-number hyphen brands, `MIU`/`KG` and hyphen casing, same-brand `MedicineTile`
  pairs (Augmentin 625 mg vs 1 g; Nebcin 20 mg/2 ml vs 80 mg/2 ml), 82 goldens passing
  without regeneration.
- Verification: `flutter test` 373/373; adds `flutter test test/golden` → 82/82 with no
  `--update-goldens`; adds release APK sizes and bundled catalog size/version:
  armeabi-v7a 34,335,417 B, arm64-v8a 38,465,605 B, x86_64 40,923,201 B,
  catalog 30,945,280 B, `kCatalogDataVersion` 3.
- Manual flow: adds `"panadol"` and `"augmentin 1g"` alongside `"بانادول"`.
- Blocked/ask-first heading now points at `docs/archive/FIXUP_PROMPT.md` and labels it
  historical.

### 2.5 `docs/STATE.md` (+25 / −1)

- Last updated: 2026-11-03 → **2026-11-04**.
- Adds a **"Docs reconciliation (2026-11-04)"** section summarising:
  - `CHANGES.md` already had the Stage 2 history;
  - the real equivalents rule in `feature-2.md`;
  - 25,066 denominator / price fix / `kCatalogDataVersion` 3 in `DATA_QUALITY.md`;
  - 373 tests, version 3, dose fix, 82 goldens, release APK sizes in
    `PROGRESS_REPORT.md`;
  - `pharmacy_tools.dart` / `pharmacy_hours_page.dart` reconciliation and the
    `FIXUP_PROMPT.md` archive move in `feature-6.md`;
  - final-pass checks: row counts unchanged, portal search English + Arabic, alert names
    `isolateLtr()`-wrapped, `"panadol"` / `"augmentin 1g"` added to the manual flow;
  - **no code, ranking, safety or privacy behaviour changed**.

### 2.6 `docs/ux/feature-2.md` (+19 / −15)

Home:

- Common-medicine chips now document resolution from
  `assets/mock/top_medicines.json` against the bundled catalog (up to 8), so the home
  rail never loads all 25k rows.

Search:

- Barcode button now opens the scanner (`/scan`, Feature 5) instead of "coming soon".
- Summary casing fixed: `500 mg · tablet · 20` → `500 mg · Tablet · 20`.

Medicine page — equivalents rule rewritten:

- Replaces the `MedicineMatching.isEquivalentCandidate` description with
  **`MedicineMatching.exactAlternatives`** as the single source of truth.
- Requirement: **identical active-ingredient set**, **overlapping dosage form**,
  **overlapping normalised strength**.
- Combination products: parsed strength-component count must equal ingredient count.
- Unparsed strength/form products are never comparable: they never appear as
  alternatives and never receive alternatives (the page shows the
  "equivalents can't be shown" hint).
- Capped at 4 in-stock candidates under the `MedicalNoticeBanner`.
- The separate **"Same ingredient, different strength or form. Ask your pharmacist."**
  list (`relatedAlternatives`) is never counted in "N equivalents are in stock".
- Data quality wording kept: no invented ingredient line; cleaned English raw name for
  unparsed products.

Shared widgets:

- Adds `MedicineTile`, which renders the **strength · form · pack** summary
  (`500 mg · Tablet · 24`) so packs of the same brand remain distinguishable, alongside
  `FreshnessLabel`, `AlternativeCard`, `AppFilterChip`/`FilterChipsRow` and
  `SearchPharmacyCard`.

### 2.7 `docs/ux/feature-4.md` (+5 / −2)

- Alerts follow list and alert rows: medicine names are wrapped with `isolateLtr()` so
  Latin names stay LTR inside the RTL layout.
- Notifications: the medicine name is wrapped with `isolateLtr()` before being placed in
  the notification text (in addition to fire-time localization). No medical advice and no
  exclamation mark.

### 2.8 `docs/ux/feature-6.md` (+7 / −6)

- Stock writes are documented as going through
  **`PharmacyTools`** (`application/pharmacy_tools.dart`) — the single writer that always
  uses the bound pharmacy id.
- Removes stale references to `PortalActions`.
- Updates the presented file list:
  - `application/portal_actions.dart` → `application/pharmacy_tools.dart`
    (`PharmacyTools`);
  - `presentation/hours_editor_page.dart` → `presentation/pharmacy_hours_page.dart`.
- Portal catalog search is documented as **English and Arabic** (existing normalised
  search), not Arabic-only.

### 2.9 `docs/FIXUP_PROMPT.md` → `docs/archive/FIXUP_PROMPT.md` (+2 / −0)

- File moved under `docs/archive/`.
- Two lines added at the top:

  > **Historical.** All steps are done except applicationId, launcher icon and Cairo fonts.

- Content otherwise unchanged.

---

## 3. What was removed

- `docs/FIXUP_PROMPT.md` at its old path (moved to `docs/archive/FIXUP_PROMPT.md`).
- Stale references to `PortalActions` and `application/portal_actions.dart`.
- Stale reference to `presentation/hours_editor_page.dart`.
- Stale equivalent-check name `MedicineMatching.isEquivalentCandidate`.
- Stale "barcode … shows coming soon" wording.
- Stale 25,070 denominator and the wrong "Rows with a price = 25,070" value.
- Stale counts: 361 tests, 76 goldens, `kCatalogDataVersion` 2.

## 4. What was added

- `kCatalogDataVersion` = 3 in the data-quality source table.
- Explicit denominator rule (25,066 kept rows).
- Exact-alternatives specification (ingredient set + form + strength + combination rule +
  unparsed exclusion + related-list separation).
- `MedicineTile` strength/form/pack summary documentation.
- Dose-safe parsing section and Stage 2 follow-up test coverage.
- Release APK sizes and golden verification command.
- `isolateLtr()` alert-name handling.
- Historical note and archive location for `FIXUP_PROMPT.md`.
- Docs-reconciliation entries in `CHANGES.md` and `docs/STATE.md`.

---

## 5. Verification

- Documentation-only change: **no Dart, Gradle, asset or DB modification**.
- No test run was required by the commit; it records the already-green state:
  `flutter analyze` clean, **373/373 tests**, **82/82 goldens** without
  `--update-goldens`.
- Row counts were re-checked against `assets/db/drugs_manifest.json` and
  `tool/data/raw/db_build_stats.json` and left unchanged
  (2,308 / 14,548 / 2,622 / 3,355 against 25,066 kept).
- Behavioural guarantees: no code, ranking, safety or privacy behaviour changed.

---

**Review focus**

1. Counts and denominators in `docs/DATA_QUALITY.md` against the manifest/build stats.
2. Exact-alternatives wording in `docs/ux/feature-2.md` against
   `lib/shared/domain/medicine_matching.dart`.
3. File names in `docs/ux/feature-6.md` against `lib/features/pharmacy_portal/`.
4. Links to `docs/archive/FIXUP_PROMPT.md` from `README.md` and the progress report.
