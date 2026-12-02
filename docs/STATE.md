# Wafra — project state

Last updated: 2026-11-06 · Flutter 3.47.6 / Dart 3.13.5 · Windows

## What this is
Wafra (وفرة) helps people in Egypt find medicine that is actually in stock
(pilot: Kafr Az-Zayyat). Arabic default, RTL-first, English parity. Phase 1
ships real medicine data (Egyptian drug database, CC0) with **labelled mock
pharmacies and stock**. No Firebase, one flavour, `--dart-define` env, maps are
list-only ("Open in Google Maps").

## Current state
- `flutter analyze` clean · `flutter test` 373/373 green · debug + release APKs build.
- **Pre-pilot packaging is done** (2026-11-06): Android id
  `io.github.abdelrahman22wanas.wafra`, bundled Cairo 400/600/800, new
  legacy/round/adaptive launcher icon, and English/Arabic privacy drafts.
  See `CHANGES.md`.
- Features 1, 2, 2b, 3, 4, 5, 6 and 7 are done. Paused after Feature 7 per plan.
- **Stage 2 (Phase B) is done and its acceptance checks are complete**: bidi-safe
  drug names, English search normalisation, a catalog data-quality rebuild
  (schema v2), recent-search migration and the follow-up dose/casing/variant/
  golden checks (see below). Stage 1 (exact-only equivalents) is accepted.
- Feature 3 was revised: a patient **report is a `PharmacyDispute`, not a stock
  status** (see below).
- Feature 4 alerts only fire for stock changes made **on this device** (labelled
  in the UI); a push backend is a later phase.
- Feature 5 links are **personal and device-only** (never verified). A later
  backend should replace them with pharmacy-verified barcode mappings.
- Feature 6 binds a verified pharmacist to one pharmacy derived from the account
  phone (labelled mock); edits, reports and hours are device-local until a backend
  links accounts to real pharmacies.

## Roadmap
| # | Feature | Status |
|---|---------|--------|
| 1 | Sign in + onboarding | Done |
| 2 | Search + availability + medicine page | Done |
| 2b | Real drug catalog (bundled SQLite) | Done |
| 3 | Pharmacy details + "Report wrong stock" | Done (patient reports = disputes) |
| 4 | Alerts + saved | Done (local-only; see `docs/ux/feature-4.md`) |
| 5 | Barcode scanner | Done (personal device-only links; see `docs/ux/feature-5.md`) |
| 6 | Pharmacy tools (stock quick update, reports inbox, hours) | Done (see `docs/ux/feature-6.md`) |
| 7 | Shared components gallery + golden tests | Done (see below; goldens are platform-specific) |

## Stage 2 (Phase B) — bidi, search, data quality
Stage 1 shipped **exact-only equivalents**. Stage 2 keeps ranking, safety and
privacy behaviour unchanged and adds:

### Bidi-safe drug names
- Drug names are commercial English names in both UI languages. In an RTL
  layout a bare `Text` can reorder digits, slashes and Latin punctuation, so
  `lib/core/widgets/drug_name.dart` provides `DrugName` (forces
  `TextDirection.ltr` for the name while the surrounding layout stays RTL) and
  `DrugName.rich` for highlighted search suggestions. `lib/core/utils/bidi.dart`
  provides `isolateLtr()` (FSI/PDI) for names embedded in sentences,
  notifications, snackbars and semantics labels.
- Applied to the medicine tile, alternative card, medicine page header, related
  chips, search suggestions / recent / common chips, home common chips, alerts
  (titles + notifications), the follow and report sheets, the barcode link and
  links pages, pharmacy portal stock updates and reports inbox, pharmacy details
  and notification text.
- New RTL widget + golden coverage (`test/core/widgets/drug_name_test.dart`,
  `test/golden/bidi_golden_test.dart`) for a long English name, a name with
  digits and a name with a slash (6 goldens: 3 names × light/dark).

### English search normalisation
- `lib/core/utils/search_normalizer.dart`: case and punctuation (`.`, `-`, `/`,
  `+`, `&`) are ignored, `gm` folds to `g`, and numbers join their units, so
  `"augmentin 1g"`, `"augmentin 1 gm"` and `"AUGMENTIN 1 GM 14 F.C. TABS."`
  match. `"F.C." == "FC"`. Arabic normalisation (alef forms, ta marbuta, tashkeel,
  Arabic-Indic digits) is unchanged; mixed `"بانادول 500"` works.
- Match order: exact brand → brand prefix → brand / name / display contains →
  ingredient → Arabic alias → token-only. Capped at 30 results, 250 ms debounce,
  < 100 ms per query against the shipped DB.
- `normalizeIdentity()` preserves the previous normalisation so deterministic
  `med-*` product IDs never change.
- Recent searches moved to `recent_searches_v2`; legacy `recent_searches_v1`
  Arabic entries are resolved through the repository to English display names on
  first load (raw value kept when unresolvable), then v1 is removed.

### Catalog data quality (schema v2)
- The bundled DB was rebuilt (`dart run tool/build_drug_db.dart`):
  **25,070 source rows → 25,066 kept** (4 duplicates dropped). `user_version`
  and manifest `schemaVersion` are **2**; `kCatalogDataVersion` is **3**
  (bumped after the dose/casing rebuild) and the manifest `buildDate` is
  `2026-11-03T10:51:50Z`.
- Schema v2 adds `name_norm`, `name_ar_norm`, `display_name`, `display_norm` and
  spaced `search_text`; `search_index` stays an unspaced concatenation. FTS5
  indexes `search_text`; indexed `LIKE` is merged when FTS returns fewer than the
  cap.
- Rows with no scientific name show **no ingredient line** (nothing is invented).
- Products with an unparsed strength or form display the cleaned English raw name
  including dose and pack text (`MedicineParser.cleanDisplayName`: title-cased,
  keeping `F.C.`, `GM`, `MG`, `ML`, `MCG`, `MIU`, `IU`, `UI`, `KG` uppercase and
  decimal concentrations like `0.5ML`). Hyphenated brands title-case per segment
  (`Abivit-A`, `Acnetin-A`, `5-Fluorouracil-Ebewe`) while `5-HT` stays uppercase.
- `assets/mock/top_medicines.json` and the 10 mock medicines use English display
  names with Arabic aliases for search. The 25,066 kept-row denominator is used
  in all docs and the manifest.

### Stage 2 follow-up acceptance checks (2026-11-03)
- **One casing rule**: every display name is **title case**, produced by
  `MedicineParser.cleanDisplayName`. Parsed products use the cleaned parsed
  brand; unparsed products use the cleaned raw name. `F.C.`, `GM`, `MG`, `ML`,
  `MCG`, `MIU`, `IU`, `UI`, `KG` and decimal concentrations keep their exact
  form, including when punctuation hugs the token (`20 ML(N/A)`, `(N/A)`).
  Hyphen segments are title-cased (`Abivit-A`, `Acnetin-A`, `Co-Amoxiclav`,
  `Pre-Filled`, `5-Fluorouracil-Ebewe`); a single letter after the hyphen stays
  uppercase and `5-HT` keeps its short segment uppercase. Leading-number brands
  are no longer split off as pack counts (`5-FLUOROURACIL-EBEWE` keeps its `5`).
  The DB was rebuilt after the change (same 25,066 rows, 30,945,280 bytes).
- **Decimal doses**: of the 758 rows on the cleaned-raw display path, **none**
  lose a decimal point (`0.5 MG`, `2.5ML`, `12.5MG`, …). Parsed products show
  the brand and the dose in the summary line; the non-literal cases are numeric
  reformatting (`1.2G` → `1200 mg`, `1 GM` → `1000 mg`) or combination
  products.
- **Dose safety (thousands)**: 43 `x.yyy` IU/UI/MCG tokens audited; **0 are
  stored as the small decimal**. European thousands apply only to count units:
  `A-VITON 50.000 I.U. 20 CAPS.` → `50000 iu` (was `50 iu`), `BION GOLD
  10.000 MCG 30 TABS.` → `10000 mcg`. Real decimals stay decimal
  (`CITRO-K 1.102G/5ML` → `1102 mg / 5 ml`, `3.125MG`, `2.275 MG`,
  `96.805 %`). Rows whose dose does not parse
  (`ABIVIT-A 50.000 I.U. … (CANCELLED)`,
  `BONEDIVITON 50.000 I.U. SYRUP 2.5 ML 4 DOSES`,
  `SEDONASE 750.000 I.U. VIAL (N/A YET)`) keep the dose as text in
  `display_name`; `strength` stays `null`, never `50`.
- **Telling variants apart**: `MedicineTile` shows the same
  `strength · form · pack` summary as search suggestions. Panadol Advance 24
  and 48 both display `Panadol Advance` but read `500 mg · Tablet · 24` and
  `500 mg · Tablet · 48`; Augmentin reads `625 mg · Tablet · 10` vs
  `1000 mg · Tablet · 14`; Nebcin reads `20 mg / 2 ml · Injection` vs
  `80 mg / 2 ml · Injection`. The display-name rule is unchanged.
- **Goldens**: **82** PNGs, all last modified **2026-11-03
  08:35:40–08:35:45**. Against the 76-file baseline (created 2026-10-12
  15:43–15:54) exactly **4 changed** — `medicine_tile_{light,dark}_{ltr,rtl}.png`
  — and **6 are new** bidi files
  (`bidi_{digits,long,slash}_{light,dark}_rtl.png`); the other 72 are
  pixel-identical. This round changed no golden pixels:
  `flutter test test/golden` is **82/82** without `--update-goldens`.
- **Release APKs** (`--split-per-abi --dart-define=ALLOW_MOCKS_IN_RELEASE=true`):
  armeabi-v7a **34,671,334 B** · arm64-v8a **38,801,522 B** · x86_64
  **41,259,114 B**; `assets/db/drugs_v1.db` 30,945,280 B. Version `0.1.4+5`,
  `applicationId`/`namespace` `io.github.abdelrahman22wanas.wafra`. The release
  manifest requests `CAMERA`, `POST_NOTIFICATIONS`, `VIBRATE`, `INTERNET` and
  `ACCESS_NETWORK_STATE`; the last two come from Google ML Kit’s
  `transport-backend-cct` dependency, not from Wafra code. `INTERNET` and
  `ACCESS_NETWORK_STATE` are disclosed in the privacy drafts; whether to remove
  the ML Kit diagnostics dependency is an open privacy decision.

### Docs reconciliation (2026-11-04)
- `CHANGES.md` already carried the full Stage 2 history (not the old
  "v0.1.1+2, edited without a Flutter SDK" text); nothing was recreated.
- `docs/ux/feature-2.md` now documents the real equivalents rule
  (`MedicineMatching.exactAlternatives`: identical ingredient set + overlapping
  form + overlapping normalised strength; combination strength components equal
  the ingredient count; unparsed products are excluded; the separate related
  list is never counted), the barcode button opening `/scan` (Feature 5), the
  home rail resolving `assets/mock/top_medicines.json`, and the `MedicineTile`
  **strength · form · pack** summary.
- `docs/DATA_QUALITY.md` uses 25,066 kept rows as the denominator for every
  share except the source-row line, fixes "Rows with a price" to 25,066, and
  records `kCatalogDataVersion` = 3.
- `docs/PROGRESS_REPORT.md` refreshed to 373 tests, `kCatalogDataVersion` 3, the
  dose-parsing fix, 82 goldens and the current release APK sizes.
- `docs/ux/feature-6.md` file names reconciled (`pharmacy_tools.dart`,
  `pharmacy_hours_page.dart`); `FIXUP_PROMPT.md` moved to
  `docs/archive/FIXUP_PROMPT.md` with the historical note.
- Final pass: row counts re-checked against the manifest/build stats (unchanged),
  portal search documented as English and Arabic, alert names documented as
  `isolateLtr()`-wrapped, and `"panadol"` / `"augmentin 1g"` added to the manual
  flow.
- No code, ranking, safety or privacy behaviour changed.

### Stage 2 key files
- Bidi: `lib/core/utils/bidi.dart`, `lib/core/widgets/drug_name.dart`.
- Search: `lib/core/utils/search_normalizer.dart`,
  `lib/shared/data/db/catalog_database.dart` (schema v2 search/ranking),
  `lib/shared/data/catalog_providers.dart` (recent-search migration),
  `lib/shared/data/catalog_repository.dart` (mock English/Arabic aliases).
- Data: `tool/build_drug_db.dart`, `lib/core/utils/medicine_parser.dart`
  (`cleanDisplayName`), `lib/core/widgets/medicine_tile.dart`,
  `assets/db/drugs_v1.db`, `assets/db/drugs_manifest.json`,
  `assets/mock/top_medicines.json`.
- Tests: `test/golden/bidi_golden_test.dart`,
  `test/core/widgets/drug_name_test.dart`,
  `test/features/search/recent_searches_test.dart`,
  `test/shared/data/catalog_database_test.dart`,
  `test/core/utils/medicine_parser_test.dart`,
  `test/tool/build_drug_db_test.dart`.

## Feature 3 in one paragraph
Only a trusted source (`StockUpdateSource {pharmacist, pos}`) sets a
`StockStatus`. A patient report is a `PharmacyDispute`
(`StockDisputeReason {notThere, wrongItem, closed}`) that: never sets/refreshes a
status, never promotes a tier; marks the record **"Needs check"**; and replaces
the reliability input with `RankingConfig.disputedReliability` (0.25). Ranking
weights and tier order are untouched. A dispute expires after
`RankingConfig.disputeExpiry` (48 h). A confirmed pharmacist update clears it.
One report per device per day (`anonymousInstallIdProvider`, SharedPreferences
key `anonymous_install_id`). Disputed records are excluded from the main
in-stock **count** but still **listed** (medicine page, pharmacy "In stock here"
capped at 20, search counts).

## Key files
- Stock model: `lib/shared/models/stock_update.dart`,
  `lib/shared/models/stock_dispute.dart`.
- Types: `lib/shared/domain/stock_types.dart` (`StockCandidate`,
  `PharmacyMedicine`, `PharmacyStockListing`).
- Ranking: `lib/shared/domain/ranking.dart` (`hasActiveDispute`,
  `RankedPharmacy.needsCheck`); config `lib/core/config/ranking_config.dart`.
- Repos: `lib/shared/data/catalog_repository.dart` (mock),
  `lib/shared/data/sqlite_catalog_repository.dart` (bundled DB).
- Providers: `lib/shared/data/catalog_providers.dart`
  (`anonymousInstallIdProvider`, `pharmacyInStockProvider`,
  `pharmacyMedicinesProvider`, `rankedPharmaciesProvider`,
  `stockVersionProvider`).
- UI: `lib/core/widgets/report_sheet.dart`,
  `lib/core/widgets/stock_status_badge.dart`,
  `lib/core/widgets/search_pharmacy_card.dart`,
  `lib/core/widgets/pharmacy_card.dart`,
  `lib/core/widgets/save_heart_button.dart`,
  `lib/core/widgets/alert_bell_button.dart`,
  `lib/core/widgets/permission_explainer.dart`,
  `lib/features/medicines/presentation/medicine_details_page.dart`,
  `lib/features/pharmacies/presentation/pharmacy_details_page.dart`.

## Feature 4 key files
- Alerts: `lib/features/alerts/application/alerts_providers.dart`
  (`AlertMonitor`, `alertMonitorProvider` kept alive by the shell),
  `domain/restock_alert.dart`, `domain/alert_matching.dart`
  (`kAlertRepeatWindow` 24 h, `alertSuppressionFor`),
  `data/alerts_repository.dart` (keys `restock_alerts_v2`,
  `restock_alert_events_v1`), `presentation/alerts_page.dart`,
  `presentation/follow_sheet.dart`.
- Saved: `lib/features/saved/application/saved_providers.dart`,
  `domain/saved_items.dart`, `data/saved_repository.dart`
  (keys `saved_medicines_v1`, `saved_pharmacies_v1`),
  `presentation/saved_page.dart`.
- Notifications: `lib/core/notifications/notification_service.dart`
  (`LocalNotificationService` / `NoopNotificationService`, channel
  `wafra_stock_alerts_v1`).
- Firing reuses the ranking leaf `classifyCandidate` in
  `lib/shared/domain/ranking.dart`; freshness `kStockFreshnessThreshold` (24 h).

## Feature 5 key files
- Domain: `lib/features/barcode/domain/barcode.dart`
  (`normalizeBarcode`, `isValidBarcode`, `BarcodeDeduplicator`,
  `kBarcodeRescanCooldown` 2 s), `domain/barcode_link.dart`
  (`BarcodeLink`, `BarcodeLinkSource {user, pharmacy}`).
- Data: `lib/features/barcode/data/barcode_repository.dart`
  (`BarcodeRepository` + `LocalBarcodeRepository`, key `barcode_links_v1`).
- Camera seam: `lib/features/barcode/application/scanner_device.dart`
  (`ScannerDevice`, `ScannerStatus {ready, permissionDenied, unavailable}`),
  `mobile_scanner_device.dart` (real `MobileScannerDevice`).
- Providers: `lib/features/barcode/application/barcode_providers.dart`
  (`barcodeRepositoryProvider`, `scannerDeviceFactoryProvider`,
  `barcodeLinksProvider`, `linkedMedicineProvider`, `barcodeLinksListProvider`,
  `CameraAccess`/`cameraAccessProvider`, `openAppSettingsProvider`).
- UI: `lib/features/barcode/presentation/barcode_scanner_page.dart`,
  `barcode_unknown_sheet.dart`, `barcode_link_page.dart`,
  `barcode_links_page.dart`. Tokens: `scannerScrim`/`scannerOnScrim`.
- Routes: `/scan`, `/barcode-link?code=`, `/barcode-links`; a linked open uses
  `/medicine/:id?linked=1` (shows the "Linked by you" chip).

## Feature 6 key files
- Hours model: `lib/shared/models/opening_hours.dart` (`OpeningHours`, `DayHours`,
  `TimePeriod`, `HoursError`; overnight periods, `isOpenAt`,
  `currentCloseMinutesAt`, `nextOpeningFrom`, `validate`).
- Hours store: `lib/shared/data/pharmacy_hours_store.dart` (key
  `pharmacy_hours_v1`), overlaid inside both catalog repositories.
- Repos: `lib/shared/data/catalog_repository.dart`,
  `lib/shared/data/sqlite_catalog_repository.dart` gained `disputesFor`,
  `hoursFor`, `setPharmacyHours` (and `PharmacyHoursStore` overlay).
- Portal: `lib/features/pharmacy_portal/application/pharmacy_tools.dart`
  (`PharmacyTools`, `SubmitOutcome`, `SubmitResult`, `SyncResult`),
  `application/portal_providers.dart` (`myPharmacyProvider`,
  `pharmacyToolsProvider`, `syncRepositoryProvider`, `connectivityProvider`,
  `pendingUpdatesProvider`, `pharmacyReportsProvider`, `portalDisputeProvider`,
  `pharmacyHoursProvider`, `portalSearchProvider`, `portalRecentUpdatesProvider`),
  `data/sync_repository.dart` (`SyncRepository` + `LocalSyncRepository`, key
  `pharmacy_pending_updates_v1`).
- UI: `lib/features/pharmacy_portal/presentation/updates_page.dart` (own-stock
  tool), `pharmacy_reports_page.dart` (`/pharmacy/reports`),
  `pharmacy_hours_page.dart` (`/pharmacy/hours`); widgets
  `lib/core/widgets/sync_pending_badge.dart` and `openStatusLabel`
  (`lib/core/widgets/opening_status.dart`); `TwoTapStockToggle.instantConfirm`.
- Providers: `hoursVersionProvider` in
  `lib/shared/data/catalog_providers.dart` (watched where pharmacies surface).

## Feature 7 key files
- Tokens: `lib/core/theme/app_spacing.dart` (`AppSizes` icon + illustration
  scales, `buttonMinWidth` 88 / `buttonHeight` 48), `lib/core/theme/motion.dart`
  (`shimmer`, `stagger`, `staggerMax`, `pressScale`, `reduced`, `resolve`),
  `lib/core/theme/app_colors.dart` (`skeletonBase` / `skeletonHighlight`).
- Buttons: `AppTheme` uses a finite
  `minimumSize: Size(AppSizes.buttonMinWidth, AppSizes.buttonHeight)`; full-width
  buttons are explicit (`SizedBox(width: double.infinity)`). `AppTheme.light/dark`
  also take an optional `fontFamily` (used by the golden harness so button labels
  render with the loaded font).
- New widgets (`lib/core/widgets/`, all in `widgets.dart`): `offline_banner.dart`,
  `skeleton_loader.dart` (`SkeletonLoader` / `.line` / `.circle`,
  `SkeletonList`), `trust_badge.dart`, `rating_stars.dart`,
  `language_switcher.dart`, `success_check.dart`, `press_scale.dart`,
  `staggered_entrance.dart`.
- Transitions: `lib/core/theme/page_transitions.dart`
  (`SharedAxisPageTransitionsBuilder`), wired in `lib/core/theme/app_theme.dart`.
- Gallery: `lib/features/dev/ui_kit_gallery_page.dart` (theme × direction ×
  text-scale matrix); gated by `Env.galleryEnabled` (`lib/core/config/env.dart`)
  and the `/dev/gallery` route in `lib/app/router/app_router.dart`.
- Goldens: `test/golden/golden_fonts.dart`, `test/golden/golden_harness.dart`,
  `test/golden/design_system_golden_test.dart`, `test/golden/bidi_golden_test.dart`,
  images in `test/golden/goldens/` (82 = 19 components × light/dark × LTR/RTL,
  plus 6 bidi RTL cases: long / digits / slash × light/dark).
- A11y / motion: `test/accessibility/design_system_a11y_test.dart`,
  `test/accessibility/reduced_motion_test.dart`,
  `test/accessibility/button_row_text_scale_test.dart` (the button action rows in
  `PermissionExplainer`, `FollowSheet` and the pharmacy reports card must not
  overflow at 2.0× text scale, in Arabic RTL and English LTR; the first and third
  wrap, the follow sheet already fit).
- Two-button action rows that overflow at 2.0× text scale use `Wrap(spacing:
  AppSpacing.sm, runSpacing: AppSpacing.sm)` instead of `Row` (no `Expanded`), so
  the buttons stack when they do not fit; see `permission_explainer.dart` and
  `pharmacy_reports_page.dart` (`_ReportCard`) plus the gallery's report specimen.
  `follow_sheet.dart` still fits and stays a `Row`.

## How to run / check
```
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
flutter run        # emulator: Medium_Phone AVD (emulator-5554)
```

Feature 7 checks:
```
# Regenerate goldens after an intentional visual change (platform-specific —
# run on the platform whose goldens you commit):
flutter test --update-goldens test/golden

# Open the component gallery (dev builds only; single flavour):
flutter run        # then navigate to /dev/gallery
```
Note: goldens are rendered with a real Arabic-capable system font (override with
`--dart-define=WAFRA_GOLDEN_FONT=<path>`); they differ across platforms. No golden
diff images are committed.
Manual flow: sign in → OTP `123456` → role → search "بانادول" → medicine page →
Pharmacies tab → open a pharmacy → "In stock here" → search a medicine →
"Report wrong stock" → choose a reason ("Needs check" appears).

Feature 4 manual flow: medicine page → bell → pick a radius → **Follow** → Alerts
tab → **Allow** notifications (or **Not now**) → dev build **Check now** (bell
wiggle / in-tab feed) → delete a follow + **Undo**. Saved: heart on a medicine
tile, a pharmacy card, the medicine/pharmacy detail pages, and open **Saved**
from the Alerts app-bar bookmark or **Profile → Saved**.

Feature 5 manual flow (real phone — the camera needs a device): Home or the
search bar → scan icon → **Allow** camera → point at an EAN-13/EAN-8/UPC-A/Code
128 barcode. Unlinked code → "Barcode not recognised" → **Link this barcode to a
medicine** → search → pick → confirm → **Save link** (opens the medicine with a
"Linked by you" chip). Scan it again → opens straight to that medicine.
**Profile → My barcode links** lists/removes links. Type the printed number to
test manual entry; deny the camera to see the "Open settings" hint.

Feature 6 manual flow: sign in as a **pharmacist** (any phone) → the verification
screen → dev **Simulate approval** → the **Updates** tab is the own-stock tool
(the bound pharmacy is labelled mock). Search a medicine → tap a status (one tap,
"Updated to … · Undo") → **Confirm still correct** on a recent item. App-bar:
**Needs check** (`/pharmacy/reports` — empty until a patient reports at this
pharmacy), **Opening hours** (`/pharmacy/hours` — toggle a day, add a second
period, try an overnight 22:00→02:00 period, hit an overlap to see the error,
save), and the dev offline toggle (set a status offline → "Waiting to sync" →
toggle back on → queued updates drain). The patient side then shows the new
"Open now / Open until" and the Open-now filter follows the saved hours.

Release check: `flutter build apk --release --dart-define=ALLOW_MOCKS_IN_RELEASE=true`
(the release APK bundles the MLKit barcode native libs `libbarhopper_v3.so` +
on-device models, all ABIs — works offline).

## Rules enforced
- Never auto-substitute medicine; medical notice on every alternative.
- Unknown prescription status never shown as OTC.
- Ranking/weights untouched and no payment term (ask before changing).
- No hard-coded colours/sizes/strings in feature code (tokens + ARB).
- Status never colour alone; contrast ≥ 4.5:1; targets ≥ 44 dp; min text 12 sp;
  works at 200% text scale; directional insets; reduced motion respected.
- Buttons: minimum 88 × 48 (finite, from the theme); a full-width button is always
  explicit with `SizedBox(width: double.infinity)`.
- Every data screen has loading / empty / error / offline / stale states.
- Clean architecture per feature (data / domain / presentation), mock repos,
  Riverpod.

## Ask-first / open items
- The in-app “Delete account” dialog says it clears all local data, but
  `AuthRepository.wipeLocalData()` clears only the session and onboarding flag.
  Fix the wipe (or the copy) before publishing the privacy policy.
- The release APK requests `INTERNET` and `ACCESS_NETWORK_STATE` because the
  bundled Google ML Kit barcode scanner includes the `transport-backend-cct`
  diagnostics component. Wafra code makes no network calls, and the privacy
  drafts disclose ML Kit’s metrics. Decide whether to keep this dependency or
  remove/disable it before publishing; changing it requires re-testing scanning.
- Platform scope: Android is the supported pilot target. The `web/` target is a
  mock-data UI preview (it always uses `MockCatalogRepository`), and iOS is not
  configured (no `ios/` directory).
- The permanent Android `applicationId` / `namespace` is
  `io.github.abdelrahman22wanas.wafra`; keep it unchanged after publishing.
- Cairo 400/600/800 fonts and the Wafra launcher icons are now bundled.
- Any safety, privacy or ranking change — ask first.
- Release APKs are signed with the Android debug key (`build.gradle.kts` still
  has the signing TODO). Create a release keystore before distributing outside
  the closed pilot.
- The 48 h dispute expiry and the 0.25 reliability input are policy choices; a
  future backend should also require 2 independent reporters before flagging.

## Next step
Stage 2 (Phase B) and its follow-up acceptance checks are done, and the
pre-pilot build is tagged `pre-pilot-1`. Feature 7 (design-system audit,
component gallery, golden + accessibility + reduced-motion tests) remains
complete. Consider a push backend so Feature 4 alerts can fire across devices, a
verified barcode mapping service so Feature 5 links are not just
personal/device-only, and a backend that links pharmacy accounts to real
pharmacies so Feature 6 stops using the phone-hash binding and its
edits/reports/hours sync across devices. Before publishing, fix the
delete-account wipe/copy mismatch and fill in the privacy-policy placeholders.
